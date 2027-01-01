package identity

import (
	"context"
	"time"
)

type ClinicRepository interface {
	Create(ctx context.Context, c *Clinic) error
	Get(ctx context.Context, id string) (*Clinic, error)
	List(ctx context.Context) ([]Clinic, error)
}

type UserRepository interface {
	Create(ctx context.Context, u *User) error
	GetByID(ctx context.Context, id string) (*User, error)
	GetByEmail(ctx context.Context, email string) (*User, error)
	GetByUsername(ctx context.Context, username string) (*User, error)
	List(ctx context.Context, clinicID string) ([]User, error)
	RecordFailedLogin(ctx context.Context, id string, max int, lockUntil time.Time) (*time.Time, error)
	ResetFailedLogins(ctx context.Context, id string) error
	SetPassword(ctx context.Context, id, hash string) error
	SetActive(ctx context.Context, id string, active bool) error
	SetLanguage(ctx context.Context, id, lang string) error
}

type RefreshTokenRepository interface {
	Create(ctx context.Context, t *RefreshToken) error
	GetByHash(ctx context.Context, hash string) (*RefreshToken, error)
	Rotate(ctx context.Context, oldID string, next *RefreshToken) error
	Revoke(ctx context.Context, id string) error
	RevokeAllForUser(ctx context.Context, userID string) (int, error)
	StartSession(ctx context.Context, userID string) (int, error)
}
