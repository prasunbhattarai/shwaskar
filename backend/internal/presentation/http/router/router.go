package router

import (
	"context"
	"log/slog"
	"net/http"
	"net/netip"
	"time"

	"github.com/go-chi/chi/v5"
	chimiddleware "github.com/go-chi/chi/v5/middleware"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/identity"
	"github.com/prasunbhattarai/shwaskar/backend/internal/application/patient"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/controller"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/middleware"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/response"
)

type Services struct {
	Auth     *identity.AuthService
	Admin    *identity.AdminService
	Patients *patient.PatientService
}

type Options struct {
	CORSOrigins    []string
	TrustedProxies []netip.Prefix
	Ping           func(ctx context.Context) error
}

func New(s Services, opts Options, log *slog.Logger) http.Handler {
	health := &controller.Health{Ping: opts.Ping, Log: log}
	account := &controller.Identity{Auth: s.Auth, Admin: s.Admin, Log: log}
	patients := &controller.Patient{Patients: s.Patients, Log: log}

	r := chi.NewRouter()
	r.Use(middleware.RealClient(opts.TrustedProxies), chimiddleware.RequestID, middleware.EchoRequestID,
		middleware.RequestLogger(log), chimiddleware.Recoverer, middleware.SecurityHeaders,
		middleware.CORS(opts.CORSOrigins))

	r.Get("/health", health.Health)
	r.Route("/api/v1", func(r chi.Router) {
		r.Get("/health", health.Health)

		r.Group(func(r chi.Router) {
			r.Use(middleware.RateLimit(30, time.Minute, log))
			r.Post("/auth/login", account.Login)
			r.Post("/auth/refresh", account.Refresh)
			r.Post("/auth/logout", account.Logout)
		})

		r.Group(func(r chi.Router) {
			r.Use(middleware.Authenticate(s.Auth, log))

			r.Get("/auth/me", account.Me)
			r.Patch("/auth/me", account.UpdateMe)
			r.Post("/auth/change-password", account.ChangePassword)

			r.Get("/patients", patients.ListPatients)
			r.Post("/patients", patients.SavePatient)
			r.Get("/patients/{id}", patients.GetPatient)
			r.Put("/patients/{id}", patients.UpdatePatient)
			r.Delete("/patients/{id}", patients.DeletePatient)

			r.Route("/admin", func(r chi.Router) {
				r.Get("/clinics", account.ListClinics)
				r.Post("/clinics", account.CreateClinic)
				r.Get("/users", account.ListUsers)
				r.Post("/users", account.CreateUser)
				r.Post("/users/{id}/activate", account.SetUserActive(true))
				r.Post("/users/{id}/deactivate", account.SetUserActive(false))
				r.Post("/users/{id}/reset-password", account.ResetPassword)
				r.Post("/users/{id}/revoke-tokens", account.RevokeTokens)
			})
		})
	})
	r.NotFound(response.RouteNotFound(log))
	r.MethodNotAllowed(response.RouteNotFound(log))
	return r
}
