package identity

import (
	"regexp"
	"strings"
	"time"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type User struct {
	ID                  string
	ClinicID            *string
	Email               string
	Username            string
	PasswordHash        string
	DisplayName         string
	Role                shared.Role
	Language            string
	IsActive            bool
	FailedLoginAttempts int
	LockedUntil         *time.Time
	TokenVersion        int
	CreatedAt           time.Time
	UpdatedAt           time.Time
}

var emailPattern = regexp.MustCompile(`^[^\s@]+@[^\s@]+\.[^\s@]+$`)

func NormalizeEmail(s string) (string, bool) {
	s = strings.ToLower(strings.TrimSpace(s))
	return s, len(s) <= 254 && emailPattern.MatchString(s)
}
