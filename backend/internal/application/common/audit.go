package common

import (
	"context"
	"log/slog"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type Auditor struct {
	Repo shared.AuditRepository
	Log  *slog.Logger
}

func (a *Auditor) Record(ctx context.Context, actor shared.Actor, entityType, entityID, action string, meta map[string]any) {
	e := &shared.AuditEntry{
		UserID:     actor.UserID,
		ClinicID:   actor.ClinicID,
		EntityType: entityType,
		EntityID:   entityID,
		Action:     action,
		Metadata:   meta,
		IP:         actor.IP,
		UserAgent:  actor.UserAgent,
	}
	if err := a.Repo.Record(ctx, e); err != nil {
		a.Log.Error("audit write failed", "err", err, "entity", entityType, "id", entityID, "action", action)
	}
}
