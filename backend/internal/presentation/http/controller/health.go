package controller

import (
	"context"
	"log/slog"
	"net/http"
	"time"

	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/response"
)

type Health struct {
	Ping func(ctx context.Context) error
	Log  *slog.Logger
}

func (c *Health) Health(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 2*time.Second)
	defer cancel()
	status, code := "healthy", http.StatusOK
	if err := c.Ping(ctx); err != nil {
		c.Log.Error("health check ping failed", "err", err)
		status, code = "database unavailable", http.StatusServiceUnavailable
	}
	response.JSON(w, r, code, map[string]any{"status": status, "service": "shwaskar-api", "version": "1.0.0"})
}
