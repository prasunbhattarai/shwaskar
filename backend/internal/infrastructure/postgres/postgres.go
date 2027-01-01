package postgres

import (
	"errors"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type Repositories struct {
	Clinics       *ClinicRepo
	Users         *UserRepo
	RefreshTokens *RefreshTokenRepo
	Patients      *PatientRepo
	Audit         *AuditRepo
}

func New(pool *pgxpool.Pool) *Repositories {
	return &Repositories{
		Clinics:       &ClinicRepo{pool},
		Users:         &UserRepo{pool},
		RefreshTokens: &RefreshTokenRepo{pool},
		Patients:      &PatientRepo{pool},
		Audit:         &AuditRepo{pool},
	}
}

func notFound(err error) error {
	if errors.Is(err, pgx.ErrNoRows) {
		return shared.ErrNotFound
	}
	return err
}

func duplicate(err error) error {
	var pgErr *pgconn.PgError
	if errors.As(err, &pgErr) && pgErr.Code == "23505" {
		return shared.ErrDuplicate
	}
	return err
}

func paging(page, limit int) (int, int) {
	if limit <= 0 || limit > 200 {
		limit = 50
	}
	if page <= 0 {
		page = 1
	}
	return limit, (page - 1) * limit
}
