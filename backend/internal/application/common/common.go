package common

import (
	"strings"
	"time"

	"github.com/google/uuid"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type SaveResult struct {
	ID       string
	Version  int
	Created  bool
	Synced   bool
	SyncedAt time.Time
}

var ClinicStaff = []shared.Role{shared.RoleHealthWorker, shared.RoleClinicAdmin, shared.RoleSuperAdmin}

func RequireRole(actor shared.Actor, roles ...shared.Role) error {
	for _, r := range roles {
		if actor.Role == r {
			return nil
		}
	}
	return shared.NewForbidden("FORBIDDEN", "Your role cannot perform this action.")
}

func MapNotFound(err error, entity string) error {
	if err == shared.ErrNotFound {
		return shared.NewNotFound(entity)
	}
	return err
}

func IsUUID(s string) bool {
	_, err := uuid.Parse(s)
	return err == nil && len(s) == 36
}

func Clean(s *string) *string {
	if s == nil {
		return nil
	}
	t := strings.TrimSpace(*s)
	if t == "" {
		return nil
	}
	return &t
}

func OrNow(t time.Time) time.Time {
	if t.IsZero() {
		return time.Now().UTC()
	}
	return t
}

func NotInFuture(t time.Time) bool { return !t.After(time.Now().Add(10 * time.Minute)) }
