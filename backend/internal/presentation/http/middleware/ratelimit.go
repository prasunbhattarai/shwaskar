package middleware

import (
	"log/slog"
	"net/http"
	"sync"
	"time"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/response"
)

type rateLimiter struct {
	mu     sync.Mutex
	limit  int
	window time.Duration
	hits   map[string]*windowCount
}

type windowCount struct {
	start time.Time
	n     int
}

func (l *rateLimiter) allow(key string) bool {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := time.Now()
	if len(l.hits) > 10000 {
		for k, c := range l.hits {
			if now.Sub(c.start) > l.window {
				delete(l.hits, k)
			}
		}
	}
	c, ok := l.hits[key]
	if !ok || now.Sub(c.start) > l.window {
		l.hits[key] = &windowCount{start: now, n: 1}
		return true
	}
	c.n++
	return c.n <= l.limit
}

func RateLimit(limit int, window time.Duration, log *slog.Logger) func(http.Handler) http.Handler {
	l := &rateLimiter{limit: limit, window: window, hits: map[string]*windowCount{}}
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			if !l.allow(clientIP(r)) {
				response.Error(w, r, log, &shared.Error{Kind: shared.KindTooManyRequests, Code: "RATE_LIMITED",
					Message: "Too many requests. Please wait a minute.", RetryAfterMinutes: 1})
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}
