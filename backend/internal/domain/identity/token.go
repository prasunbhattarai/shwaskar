package identity

import "time"

type RefreshToken struct {
	ID           string
	UserID       string
	TokenHash    string
	DeviceID     string
	TokenVersion int
	EndedByLogin bool
	ExpiresAt    time.Time
	RevokedAt    *time.Time
	CreatedAt    time.Time
}
