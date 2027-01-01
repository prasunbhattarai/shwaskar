package middleware

import (
	"context"
	"log/slog"
	"net/http"
	"strings"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/identity"
	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/response"
)

type ctxKey int

const actorKey ctxKey = 1

func Actor(ctx context.Context) shared.Actor {
	a, _ := ctx.Value(actorKey).(shared.Actor)
	return a
}

func AnonymousActor(r *http.Request) shared.Actor {
	return shared.Actor{IP: clientIP(r), UserAgent: r.UserAgent()}
}

func Authenticate(auth *identity.AuthService, log *slog.Logger) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			token, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
			if !ok || token == "" {
				response.Error(w, r, log, shared.NewUnauthorized("UNAUTHORIZED", "Missing or expired access token."))
				return
			}
			actor, err := auth.Authenticate(r.Context(), strings.TrimSpace(token))
			if err != nil {
				response.Error(w, r, log, err)
				return
			}
			actor.IP, actor.UserAgent = clientIP(r), r.UserAgent()
			next.ServeHTTP(w, r.WithContext(context.WithValue(r.Context(), actorKey, actor)))
		})
	}
}
