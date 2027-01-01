package postgres

import (
	"context"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/identity"
	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type ClinicRepo struct{ pool *pgxpool.Pool }

func (r *ClinicRepo) Create(ctx context.Context, c *identity.Clinic) error {
	return duplicate(r.pool.QueryRow(ctx, `
		INSERT INTO clinics (id, name, code, district, province)
		VALUES ($1, $2, $3, $4, $5) RETURNING created_at`,
		c.ID, c.Name, c.Code, c.District, c.Province).Scan(&c.CreatedAt))
}

func (r *ClinicRepo) Get(ctx context.Context, id string) (*identity.Clinic, error) {
	var c identity.Clinic
	err := r.pool.QueryRow(ctx, `SELECT id, name, code, district, province, created_at FROM clinics WHERE id = $1`, id).
		Scan(&c.ID, &c.Name, &c.Code, &c.District, &c.Province, &c.CreatedAt)
	if err != nil {
		return nil, notFound(err)
	}
	return &c, nil
}

func (r *ClinicRepo) List(ctx context.Context) ([]identity.Clinic, error) {
	rows, err := r.pool.Query(ctx, `SELECT id, name, code, district, province, created_at FROM clinics ORDER BY name`)
	if err != nil {
		return nil, err
	}
	return pgx.CollectRows(rows, func(row pgx.CollectableRow) (identity.Clinic, error) {
		var c identity.Clinic
		err := row.Scan(&c.ID, &c.Name, &c.Code, &c.District, &c.Province, &c.CreatedAt)
		return c, err
	})
}

type UserRepo struct{ pool *pgxpool.Pool }

const userColumns = `id, clinic_id, email, username, password_hash, display_name, role, language,
	is_active, failed_login_attempts, locked_until, token_version, created_at, updated_at`

func scanUser(row pgx.Row) (*identity.User, error) {
	var u identity.User
	err := row.Scan(&u.ID, &u.ClinicID, &u.Email, &u.Username, &u.PasswordHash, &u.DisplayName, &u.Role, &u.Language,
		&u.IsActive, &u.FailedLoginAttempts, &u.LockedUntil, &u.TokenVersion, &u.CreatedAt, &u.UpdatedAt)
	if err != nil {
		return nil, notFound(err)
	}
	return &u, nil
}

func (r *UserRepo) Create(ctx context.Context, u *identity.User) error {
	return duplicate(r.pool.QueryRow(ctx, `
		INSERT INTO users (id, clinic_id, email, username, password_hash, display_name, role, language, is_active)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING created_at, updated_at`,
		u.ID, u.ClinicID, u.Email, u.Username, u.PasswordHash, u.DisplayName, u.Role, u.Language, u.IsActive).
		Scan(&u.CreatedAt, &u.UpdatedAt))
}

func (r *UserRepo) GetByID(ctx context.Context, id string) (*identity.User, error) {
	return scanUser(r.pool.QueryRow(ctx, `SELECT `+userColumns+` FROM users WHERE id = $1`, id))
}

func (r *UserRepo) GetByEmail(ctx context.Context, email string) (*identity.User, error) {
	return scanUser(r.pool.QueryRow(ctx, `SELECT `+userColumns+` FROM users WHERE email = lower($1)`, email))
}

func (r *UserRepo) GetByUsername(ctx context.Context, username string) (*identity.User, error) {
	return scanUser(r.pool.QueryRow(ctx, `SELECT `+userColumns+` FROM users WHERE lower(username) = lower($1)`, username))
}

func (r *UserRepo) List(ctx context.Context, clinicID string) ([]identity.User, error) {
	rows, err := r.pool.Query(ctx, `SELECT `+userColumns+` FROM users
		WHERE ($1 = '' OR clinic_id = $1) ORDER BY display_name`, clinicID)
	if err != nil {
		return nil, err
	}
	return pgx.CollectRows(rows, func(row pgx.CollectableRow) (identity.User, error) {
		u, err := scanUser(row)
		if err != nil {
			return identity.User{}, err
		}
		return *u, nil
	})
}

func (r *UserRepo) RecordFailedLogin(ctx context.Context, id string, max int, lockUntil time.Time) (*time.Time, error) {
	var locked *time.Time
	err := r.pool.QueryRow(ctx, `
		UPDATE users SET
			locked_until = CASE WHEN failed_login_attempts + 1 >= $2 THEN $3 ELSE locked_until END,
			failed_login_attempts = CASE WHEN failed_login_attempts + 1 >= $2 THEN 0
				ELSE failed_login_attempts + 1 END,
			updated_at = NOW()
		WHERE id = $1
		RETURNING CASE WHEN locked_until > NOW() THEN locked_until END`, id, max, lockUntil).Scan(&locked)
	return locked, notFound(err)
}

func (r *UserRepo) exec(ctx context.Context, sql string, args ...any) error {
	tag, err := r.pool.Exec(ctx, sql, args...)
	if err == nil && tag.RowsAffected() == 0 {
		return shared.ErrNotFound
	}
	return err
}

func (r *UserRepo) ResetFailedLogins(ctx context.Context, id string) error {
	return r.exec(ctx, `UPDATE users SET failed_login_attempts = 0, locked_until = NULL, updated_at = NOW()
		WHERE id = $1`, id)
}

func (r *UserRepo) SetPassword(ctx context.Context, id, hash string) error {
	return r.exec(ctx, `UPDATE users SET password_hash = $2, failed_login_attempts = 0, locked_until = NULL,
		updated_at = NOW() WHERE id = $1`, id, hash)
}

func (r *UserRepo) SetActive(ctx context.Context, id string, active bool) error {
	return r.exec(ctx, `UPDATE users SET is_active = $2, updated_at = NOW() WHERE id = $1`, id, active)
}

func (r *UserRepo) SetLanguage(ctx context.Context, id, lang string) error {
	return r.exec(ctx, `UPDATE users SET language = $2, updated_at = NOW() WHERE id = $1`, id, lang)
}

type RefreshTokenRepo struct{ pool *pgxpool.Pool }

func (r *RefreshTokenRepo) Create(ctx context.Context, t *identity.RefreshToken) error {
	return notFound(r.pool.QueryRow(ctx, `
		WITH u AS (SELECT id FROM users WHERE id = $1 AND token_version = $5 FOR SHARE)
		INSERT INTO refresh_tokens (user_id, token_hash, device_id, expires_at, token_version)
		SELECT u.id, $2, $3, $4, $5 FROM u RETURNING id, created_at`,
		t.UserID, t.TokenHash, t.DeviceID, t.ExpiresAt, t.TokenVersion).Scan(&t.ID, &t.CreatedAt))
}

func (r *RefreshTokenRepo) GetByHash(ctx context.Context, hash string) (*identity.RefreshToken, error) {
	var t identity.RefreshToken
	err := r.pool.QueryRow(ctx, `
		SELECT id, user_id, token_hash, device_id, expires_at, revoked_at, created_at, token_version, ended_by_login
		FROM refresh_tokens WHERE token_hash = $1`, hash).
		Scan(&t.ID, &t.UserID, &t.TokenHash, &t.DeviceID, &t.ExpiresAt, &t.RevokedAt, &t.CreatedAt,
			&t.TokenVersion, &t.EndedByLogin)
	if err != nil {
		return nil, notFound(err)
	}
	return &t, nil
}

func (r *RefreshTokenRepo) Rotate(ctx context.Context, oldID string, next *identity.RefreshToken) error {
	return pgx.BeginFunc(ctx, r.pool, func(tx pgx.Tx) error {
		var userID string
		if err := tx.QueryRow(ctx, `SELECT id FROM users WHERE id = $1 AND token_version = $2 FOR UPDATE`,
			next.UserID, next.TokenVersion).Scan(&userID); err != nil {
			return notFound(err)
		}
		var used, replacementUnused bool
		if err := tx.QueryRow(ctx, `
			SELECT t.revoked_at IS NOT NULL, n.id IS NOT NULL AND n.revoked_at IS NULL
			FROM refresh_tokens t LEFT JOIN refresh_tokens n ON n.id = t.replaced_by
			WHERE t.id = $1`, oldID).Scan(&used, &replacementUnused); err != nil {
			return notFound(err)
		}
		if used && !replacementUnused {
			return shared.ErrTokenReused
		}
		if _, err := tx.Exec(ctx, `UPDATE refresh_tokens SET revoked_at = NOW()
			WHERE revoked_at IS NULL AND (id = $1 OR id = (SELECT replaced_by FROM refresh_tokens WHERE id = $1))`,
			oldID); err != nil {
			return err
		}
		if err := tx.QueryRow(ctx, `
			INSERT INTO refresh_tokens (user_id, token_hash, device_id, expires_at, token_version)
			VALUES ($1, $2, $3, $4, $5) RETURNING id, created_at`,
			next.UserID, next.TokenHash, next.DeviceID, next.ExpiresAt, next.TokenVersion).
			Scan(&next.ID, &next.CreatedAt); err != nil {
			return err
		}
		_, err := tx.Exec(ctx, `UPDATE refresh_tokens SET replaced_by = $2 WHERE id = $1`, oldID, next.ID)
		return err
	})
}

func (r *RefreshTokenRepo) Revoke(ctx context.Context, id string) error {
	_, err := r.pool.Exec(ctx, `UPDATE refresh_tokens SET revoked_at = NOW() WHERE id = $1 AND revoked_at IS NULL`, id)
	return err
}

func (r *RefreshTokenRepo) RevokeAllForUser(ctx context.Context, userID string) (int, error) {
	return r.endSession(ctx, userID, false)
}

func (r *RefreshTokenRepo) StartSession(ctx context.Context, userID string) (int, error) {
	return r.endSession(ctx, userID, true)
}

func (r *RefreshTokenRepo) endSession(ctx context.Context, userID string, byLogin bool) (int, error) {
	version := 0
	err := pgx.BeginFunc(ctx, r.pool, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `UPDATE users SET token_version = token_version + 1, updated_at = NOW()
			WHERE id = $1 RETURNING token_version`, userID).Scan(&version); err != nil {
			return notFound(err)
		}
		_, err := tx.Exec(ctx, `UPDATE refresh_tokens
			SET revoked_at = COALESCE(revoked_at, NOW()), ended_by_login = $2
			WHERE user_id = $1 AND token_version = $3`, userID, byLogin, version-1)
		return err
	})
	return version, err
}
