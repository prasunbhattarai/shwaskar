package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"os"

	"github.com/google/uuid"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/identity"
	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
	"github.com/prasunbhattarai/shwaskar/backend/internal/infrastructure/config"
	"github.com/prasunbhattarai/shwaskar/backend/internal/infrastructure/database"
	"github.com/prasunbhattarai/shwaskar/backend/internal/infrastructure/postgres"
	"github.com/prasunbhattarai/shwaskar/backend/internal/infrastructure/security"
	"github.com/prasunbhattarai/shwaskar/backend/migrations"
)

const demoPassword = "demo1234"

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, "seed:", err)
		os.Exit(1)
	}
}

func run() error {
	if err := config.LoadDotEnv(".env"); err != nil {
		return err
	}
	cfg, err := config.Load()
	if err != nil {
		return err
	}
	if cfg.IsProduction() {
		return errors.New("refusing to seed demo accounts in production")
	}
	ctx := context.Background()
	pool, err := database.Open(ctx, cfg.DatabaseURL)
	if err != nil {
		return err
	}
	defer pool.Close()
	if err := database.Migrate(ctx, pool, migrations.FS, slog.Default()); err != nil {
		return err
	}
	repos := postgres.New(pool)

	clinics := []identity.Clinic{
		{ID: "cln_ghandruk_001", Name: "Ghandruk Health Post", Code: "GHD-001", District: "Kaski", Province: "Gandaki"},
		{ID: "cln_pokhara_wrh", Name: "Western Regional Hospital, Pokhara", Code: "WRH-001", District: "Kaski", Province: "Gandaki"},
	}
	for i := range clinics {
		if _, err := repos.Clinics.Get(ctx, clinics[i].ID); err == nil {
			continue
		}
		if err := repos.Clinics.Create(ctx, &clinics[i]); err != nil {
			return fmt.Errorf("clinic %s: %w", clinics[i].ID, err)
		}
		fmt.Println("created clinic", clinics[i].ID)
	}

	users := []struct {
		username, name, clinic string
		role                   shared.Role
		active                 bool
	}{
		{"sita", "Sita Thapa", "cln_ghandruk_001", shared.RoleHealthWorker, true},
		{"ghandruk.admin", "Ram Gurung", "cln_ghandruk_001", shared.RoleClinicAdmin, true},
		{"dr.sharma", "Dr. Anish Sharma", "cln_pokhara_wrh", shared.RoleSpecialist, true},
		{"inactive", "Former Worker", "cln_ghandruk_001", shared.RoleHealthWorker, false},
	}
	for _, u := range users {
		if _, err := repos.Users.GetByUsername(ctx, u.username); err == nil {
			continue
		}
		hash, err := security.HashPassword(demoPassword)
		if err != nil {
			return err
		}
		clinic := u.clinic
		rec := &identity.User{ID: "usr_" + uuid.NewString(), ClinicID: &clinic,
			Email: u.username + "@shwaskar.local", Username: u.username,
			PasswordHash: hash, DisplayName: u.name, Role: u.role, Language: "en", IsActive: u.active}
		if err := repos.Users.Create(ctx, rec); err != nil {
			return fmt.Errorf("user %s: %w", u.username, err)
		}
		fmt.Printf("created user %s (%s), password %s\n", rec.Email, u.role, demoPassword)
	}
	return nil
}
