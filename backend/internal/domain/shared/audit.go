package shared

import (
	"context"
	"time"
)

type AuditEntry struct {
	ID         int64
	UserID     string
	ClinicID   string
	EntityType string
	EntityID   string
	Action     string
	Metadata   map[string]any
	IP         string
	UserAgent  string
	CreatedAt  time.Time
}

type AuditRepository interface {
	Record(ctx context.Context, e *AuditEntry) error
}
