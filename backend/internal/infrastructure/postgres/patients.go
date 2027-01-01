package postgres

import (
	"context"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/patient"
	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type PatientRepo struct{ pool *pgxpool.Pool }

const patientColumns = `p.id::text, p.clinic_id, p.full_name, p.date_of_birth, p.dob_approximate, p.sex, p.village,
	p.phone, p.height_cm, p.created_by, p.created_at, p.updated_at, p.version`

const latestVerdictExpr = `(SELECT qa.verdict FROM quality_assessments qa WHERE qa.screening_id = s.id
		ORDER BY qa.evaluated_at DESC LIMIT 1)`

const needsRescreenExpr = `(COALESCE(` + latestVerdictExpr + ` = 'poor', FALSE) AND s.override_reason IS NULL)`

func scanPatient(row pgx.Row, extra ...any) (*patient.Patient, error) {
	var p patient.Patient
	dest := append([]any{&p.ID, &p.ClinicID, &p.FullName, &p.DateOfBirth, &p.DOBApproximate, &p.Sex, &p.Village,
		&p.Phone, &p.HeightCm, &p.CreatedBy, &p.CreatedAt, &p.UpdatedAt, &p.Version}, extra...)
	if err := row.Scan(dest...); err != nil {
		return nil, notFound(err)
	}
	return &p, nil
}

func (r *PatientRepo) Insert(ctx context.Context, p *patient.Patient) (bool, error) {
	tag, err := r.pool.Exec(ctx, `
		INSERT INTO patients (id, clinic_id, full_name, date_of_birth, dob_approximate, sex, village, phone,
			created_by, created_at, height_cm)
		SELECT $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11
		WHERE NOT EXISTS (SELECT 1 FROM deleted_patients WHERE id = $1)
		ON CONFLICT (id) DO NOTHING`,
		p.ID, p.ClinicID, p.FullName, p.DateOfBirth, p.DOBApproximate, p.Sex, p.Village, p.Phone,
		p.CreatedBy, p.CreatedAt, p.HeightCm)
	return tag.RowsAffected() == 1, err
}

func (r *PatientRepo) Update(ctx context.Context, p *patient.Patient) error {
	return notFound(r.pool.QueryRow(ctx, `
		UPDATE patients SET full_name = $2, date_of_birth = $3, dob_approximate = $4, sex = $5, village = $6,
			phone = $7, height_cm = $8, updated_at = NOW(), version = version + 1
		WHERE id = $1 AND version = $9 RETURNING updated_at, version`,
		p.ID, p.FullName, p.DateOfBirth, p.DOBApproximate, p.Sex, p.Village, p.Phone, p.HeightCm, p.Version).
		Scan(&p.UpdatedAt, &p.Version))
}

func (r *PatientRepo) IsDeleted(ctx context.Context, id string) (bool, error) {
	var deleted bool
	err := r.pool.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM deleted_patients WHERE id = $1)`, id).Scan(&deleted)
	return deleted, err
}

func (r *PatientRepo) Get(ctx context.Context, id string) (*patient.Patient, error) {
	return scanPatient(r.pool.QueryRow(ctx, `SELECT `+patientColumns+` FROM patients p WHERE p.id = $1`, id))
}

func (r *PatientRepo) List(ctx context.Context, f patient.PatientFilter) ([]patient.PatientSummary, int, error) {
	limit, offset := paging(f.Page, f.Limit)
	tiers := f.Tiers
	if tiers == nil {
		tiers = []int{}
	}
	rows, err := r.pool.Query(ctx, `
		SELECT `+patientColumns+`, ls.started_at, ls.calculated_tier, COALESCE(ls.needs_rescreen, FALSE),
			EXISTS (SELECT 1 FROM referrals rf JOIN screenings rs ON rs.id = rf.screening_id
				WHERE rs.patient_id = p.id
				AND rf.status IN ('created', 'waitingToSend', 'received', 'underReview')),
			COUNT(*) OVER ()
		FROM patients p
		LEFT JOIN LATERAL (
			SELECT s.started_at, s.calculated_tier, `+needsRescreenExpr+` AS needs_rescreen FROM screenings s
			WHERE s.patient_id = p.id ORDER BY s.started_at DESC LIMIT 1
		) ls ON TRUE
		WHERE ($1 = '' OR p.clinic_id = $1)
		  AND ($2 = '' OR p.full_name ILIKE $2 OR p.village ILIKE $2 OR p.phone ILIKE $2)
		  AND (cardinality($3::int[]) = 0 OR ls.calculated_tier = ANY($3::int[]))
		ORDER BY lower(p.full_name)
		LIMIT $4 OFFSET $5`,
		f.ClinicID, likePattern(f.Search), tiers, limit, offset)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()
	now := time.Now()
	var out []patient.PatientSummary
	total := 0
	for rows.Next() {
		var s patient.PatientSummary
		var tier *int16
		p, err := scanPatient(rows, &s.LastScreeningDate, &tier, &s.NeedsRescreen, &s.ReferralPending, &total)
		if err != nil {
			return nil, 0, err
		}
		s.Patient = *p
		s.Age = patient.AgeOn(p.DateOfBirth, now)
		if tier != nil {
			t := int(*tier)
			s.LatestTier = &t
		}
		out = append(out, s)
	}
	return out, total, rows.Err()
}

func likePattern(s string) string {
	s = strings.TrimSpace(s)
	if s == "" {
		return ""
	}
	r := strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`)
	return "%" + r.Replace(s) + "%"
}

func (r *PatientRepo) Delete(ctx context.Context, id string) ([]string, error) {
	var keys []string
	err := pgx.BeginFunc(ctx, r.pool, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT a.storage_key FROM audio_recordings a JOIN screenings s ON s.id = a.screening_id
			WHERE s.patient_id = $1
			UNION ALL
			SELECT storage_key FROM patient_documents WHERE patient_id = $1`, id)
		if err != nil {
			return err
		}
		keys, err = pgx.CollectRows(rows, pgx.RowTo[string])
		if err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `DELETE FROM referrals
			WHERE screening_id IN (SELECT id FROM screenings WHERE patient_id = $1)`, id); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `INSERT INTO deleted_patients (id, clinic_id)
			SELECT id, clinic_id FROM patients WHERE id = $1 ON CONFLICT (id) DO NOTHING`, id); err != nil {
			return err
		}
		tag, err := tx.Exec(ctx, `DELETE FROM patients WHERE id = $1`, id)
		if err != nil {
			return err
		}
		if tag.RowsAffected() == 0 {
			return shared.ErrNotFound
		}
		return nil
	})
	return keys, err
}
