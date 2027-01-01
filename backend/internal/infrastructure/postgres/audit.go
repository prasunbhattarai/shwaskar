package postgres

import (
	"context"

	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type AuditRepo struct{ pool *pgxpool.Pool }

func (r *AuditRepo) Record(ctx context.Context, e *shared.AuditEntry) error {
	if e.Metadata == nil {
		e.Metadata = map[string]any{}
	}
	return r.pool.QueryRow(ctx, `
		INSERT INTO audit_logs (user_id, clinic_id, entity_type, entity_id, action, metadata, ip_address, user_agent)
		VALUES (NULLIF($1, ''), NULLIF($2, ''), $3, $4, $5, $6, NULLIF($7, ''), NULLIF($8, ''))
		RETURNING id, created_at`,
		e.UserID, e.ClinicID, e.EntityType, e.EntityID, e.Action, e.Metadata, e.IP, e.UserAgent).
		Scan(&e.ID, &e.CreatedAt)
}
