package app

import (
	"log/slog"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/common"
	"github.com/prasunbhattarai/shwaskar/backend/internal/application/identity"
	"github.com/prasunbhattarai/shwaskar/backend/internal/application/patient"
	"github.com/prasunbhattarai/shwaskar/backend/internal/infrastructure/postgres"
	"github.com/prasunbhattarai/shwaskar/backend/internal/infrastructure/security"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/router"
)

type Deps struct {
	Pool            *pgxpool.Pool
	JWTSecret       string
	AccessTokenTTL  time.Duration
	RefreshTokenTTL time.Duration
	Log             *slog.Logger
}

func Build(d Deps) router.Services {
	repos := postgres.New(d.Pool)
	audit := &common.Auditor{Repo: repos.Audit, Log: d.Log}
	passwords := security.Passwords{}

	return router.Services{
		Auth: &identity.AuthService{Users: repos.Users, Clinics: repos.Clinics, Refresh: repos.RefreshTokens,
			Tokens: security.NewTokenIssuer(d.JWTSecret, d.AccessTokenTTL), Passwords: passwords,
			RefreshTTL: d.RefreshTokenTTL, Audit: audit},
		Admin: &identity.AdminService{Users: repos.Users, Clinics: repos.Clinics, Refresh: repos.RefreshTokens,
			Audit: audit, Passwords: passwords},
		Patients: &patient.PatientService{Patients: repos.Patients, Audit: audit, Log: d.Log},
	}
}
