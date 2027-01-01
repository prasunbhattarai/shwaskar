package shared

import "time"

type AccessClaims struct {
	UserID   string
	Role     Role
	ClinicID string
	Name     string
	Version  int
}

type AccessTokens interface {
	Issue(c AccessClaims) (string, error)
	Verify(token string) (*AccessClaims, error)
	TTL() time.Duration
}

type PasswordHasher interface {
	Hash(password string) (string, error)
	Check(hash, password string) (bool, error)
}
