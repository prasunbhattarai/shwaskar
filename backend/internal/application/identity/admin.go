package identity

import (
	"context"
	"errors"
	"regexp"
	"strings"

	"github.com/google/uuid"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/common"
	identitydomain "github.com/prasunbhattarai/shwaskar/backend/internal/domain/identity"
	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type AdminService struct {
	Users     identitydomain.UserRepository
	Clinics   identitydomain.ClinicRepository
	Refresh   identitydomain.RefreshTokenRepository
	Audit     *common.Auditor
	Passwords shared.PasswordHasher
}

type NewClinic struct {
	ID       string
	Name     string
	Code     string
	District string
	Province string
}

var idPattern = regexp.MustCompile(`^[a-z0-9_\-]{3,64}$`)

func (s *AdminService) CreateClinic(ctx context.Context, actor shared.Actor, in NewClinic) (*identitydomain.Clinic, error) {
	if err := common.RequireRole(actor, shared.RoleSuperAdmin); err != nil {
		return nil, err
	}
	c := &identitydomain.Clinic{
		ID: strings.TrimSpace(in.ID), Name: strings.TrimSpace(in.Name), Code: strings.TrimSpace(in.Code),
		District: strings.TrimSpace(in.District), Province: strings.TrimSpace(in.Province),
	}
	if c.ID == "" {
		c.ID = "cln_" + uuid.NewString()
	}
	var v shared.Validator
	v.Check(idPattern.MatchString(c.ID), "id", "3-64 lowercase letters, digits, '_' or '-'")
	v.Check(c.Name != "", "name", "required")
	v.Check(c.Code != "", "code", "required")
	v.Check(c.District != "", "district", "required")
	v.Check(c.Province != "", "province", "required")
	if err := v.Err(); err != nil {
		return nil, err
	}
	if _, err := s.Clinics.Get(ctx, c.ID); err == nil {
		return nil, shared.NewConflict("CLINIC_EXISTS", "A clinic with this id already exists.")
	}
	if err := s.Clinics.Create(ctx, c); errors.Is(err, shared.ErrDuplicate) {
		return nil, shared.NewConflict("CLINIC_EXISTS", "A clinic with this id or code already exists.")
	} else if err != nil {
		return nil, err
	}
	s.Audit.Record(ctx, actor, "clinic", c.ID, "create", nil)
	return c, nil
}

func (s *AdminService) ListClinics(ctx context.Context, actor shared.Actor) ([]identitydomain.Clinic, error) {
	if err := common.RequireRole(actor, shared.RoleSuperAdmin, shared.RoleClinicAdmin); err != nil {
		return nil, err
	}
	return s.Clinics.List(ctx)
}

type NewUser struct {
	Email       string
	Username    string
	Password    string
	DisplayName string
	Role        shared.Role
	ClinicID    string
	Language    string
}

var usernamePattern = regexp.MustCompile(`^[a-zA-Z0-9._\-]{3,64}$`)

func (s *AdminService) CreateUser(ctx context.Context, actor shared.Actor, in NewUser) (*UserView, error) {
	if err := common.RequireRole(actor, shared.RoleSuperAdmin, shared.RoleClinicAdmin); err != nil {
		return nil, err
	}
	in.Username = strings.TrimSpace(in.Username)
	email, emailOK := identitydomain.NormalizeEmail(in.Email)
	in.DisplayName = strings.TrimSpace(in.DisplayName)
	if actor.Role == shared.RoleClinicAdmin {
		if in.Role != shared.RoleHealthWorker && in.Role != shared.RoleSpecialist {
			return nil, shared.NewForbidden("FORBIDDEN", "Clinic admins can create health workers and specialists only.")
		}
		in.ClinicID = actor.ClinicID
	}
	if in.Language == "" {
		in.Language = "en"
	}
	var v shared.Validator
	v.Check(emailOK, "email", "must be an email address")
	v.Check(usernamePattern.MatchString(in.Username), "username", "3-64 letters, digits, '.', '_' or '-'")
	v.Check(in.DisplayName != "", "displayName", "required")
	v.Check(in.Role.Valid(), "role", "unknown role")
	v.Check(in.Role == shared.RoleSuperAdmin || in.ClinicID != "", "clinicId", "required for this role")
	v.Check(in.Language == "en" || in.Language == "ne", "language", "must be en or ne")
	if err := v.Err(); err != nil {
		return nil, err
	}
	if err := validatePassword(in.Password); err != nil {
		return nil, err
	}
	if in.ClinicID != "" {
		if _, err := s.Clinics.Get(ctx, in.ClinicID); err != nil {
			return nil, common.MapNotFound(err, "clinic")
		}
	}
	if _, err := s.Users.GetByEmail(ctx, email); err == nil {
		return nil, shared.NewConflict("EMAIL_TAKEN", "This email is already in use.")
	} else if !errors.Is(err, shared.ErrNotFound) {
		return nil, err
	}
	if _, err := s.Users.GetByUsername(ctx, in.Username); err == nil {
		return nil, shared.NewConflict("USERNAME_TAKEN", "This username is already in use.")
	} else if !errors.Is(err, shared.ErrNotFound) {
		return nil, err
	}
	hash, err := s.Passwords.Hash(in.Password)
	if err != nil {
		return nil, err
	}
	u := &identitydomain.User{
		ID: "usr_" + uuid.NewString(), Email: email, Username: in.Username, PasswordHash: hash,
		DisplayName: in.DisplayName, Role: in.Role, Language: in.Language, IsActive: true,
	}
	if in.ClinicID != "" {
		u.ClinicID = &in.ClinicID
	}
	if err := s.Users.Create(ctx, u); errors.Is(err, shared.ErrDuplicate) {
		return nil, shared.NewConflict("ACCOUNT_EXISTS", "This email or username is already in use.")
	} else if err != nil {
		return nil, err
	}
	s.Audit.Record(ctx, actor, "user", u.ID, "create", map[string]any{"role": u.Role, "clinicId": in.ClinicID})
	return userView(ctx, s.Clinics, u)
}

func (s *AdminService) ListUsers(ctx context.Context, actor shared.Actor, clinicID string) ([]UserView, error) {
	if err := common.RequireRole(actor, shared.RoleSuperAdmin, shared.RoleClinicAdmin); err != nil {
		return nil, err
	}
	if actor.Role == shared.RoleClinicAdmin {
		clinicID = actor.ClinicID
	}
	users, err := s.Users.List(ctx, clinicID)
	if err != nil {
		return nil, err
	}
	clinics := map[string]*identitydomain.Clinic{}
	out := make([]UserView, 0, len(users))
	for i := range users {
		u := &users[i]
		v := UserView{ID: u.ID, Email: u.Email, Username: u.Username, DisplayName: u.DisplayName, Role: u.Role,
			Language: u.Language, IsActive: u.IsActive}
		if u.ClinicID != nil {
			c, ok := clinics[*u.ClinicID]
			if !ok {
				if c, err = s.Clinics.Get(ctx, *u.ClinicID); err != nil {
					return nil, common.MapNotFound(err, "clinic")
				}
				clinics[*u.ClinicID] = c
			}
			v.Clinic = c
		}
		out = append(out, v)
	}
	return out, nil
}

func (s *AdminService) managedUser(ctx context.Context, actor shared.Actor, userID string) (*identitydomain.User, error) {
	if err := common.RequireRole(actor, shared.RoleSuperAdmin, shared.RoleClinicAdmin); err != nil {
		return nil, err
	}
	u, err := s.Users.GetByID(ctx, userID)
	if err != nil {
		return nil, common.MapNotFound(err, "user")
	}
	if actor.Role == shared.RoleClinicAdmin {
		if u.ClinicID == nil || *u.ClinicID != actor.ClinicID || u.Role.IsAdmin() {
			return nil, shared.NewForbidden("FORBIDDEN", "You cannot manage this account.")
		}
	}
	if u.ID == actor.UserID {
		return nil, shared.NewForbidden("FORBIDDEN", "You cannot manage your own account here.")
	}
	return u, nil
}

func (s *AdminService) SetActive(ctx context.Context, actor shared.Actor, userID string, active bool) (*UserView, error) {
	u, err := s.managedUser(ctx, actor, userID)
	if err != nil {
		return nil, err
	}
	if err := s.Users.SetActive(ctx, u.ID, active); err != nil {
		return nil, err
	}
	u.IsActive = active
	if !active {
		if _, err := s.Refresh.RevokeAllForUser(ctx, u.ID); err != nil {
			return nil, err
		}
	}
	action := "activate"
	if !active {
		action = "deactivate"
	}
	s.Audit.Record(ctx, actor, "user", u.ID, action, nil)
	return userView(ctx, s.Clinics, u)
}

func (s *AdminService) ResetPassword(ctx context.Context, actor shared.Actor, userID, password string) error {
	u, err := s.managedUser(ctx, actor, userID)
	if err != nil {
		return err
	}
	if err := validatePassword(password); err != nil {
		return err
	}
	hash, err := s.Passwords.Hash(password)
	if err != nil {
		return err
	}
	if err := s.Users.SetPassword(ctx, u.ID, hash); err != nil {
		return err
	}
	if _, err := s.Refresh.RevokeAllForUser(ctx, u.ID); err != nil {
		return err
	}
	s.Audit.Record(ctx, actor, "user", u.ID, "password_reset", nil)
	return nil
}

func (s *AdminService) RevokeTokens(ctx context.Context, actor shared.Actor, userID string) error {
	u, err := s.managedUser(ctx, actor, userID)
	if err != nil {
		return err
	}
	if _, err := s.Refresh.RevokeAllForUser(ctx, u.ID); err != nil {
		return err
	}
	s.Audit.Record(ctx, actor, "user", u.ID, "tokens_revoked", nil)
	return nil
}

func (s *AdminService) EnsureSuperAdmin(ctx context.Context, email, password string) (bool, error) {
	if email == "" {
		return false, nil
	}
	email, ok := identitydomain.NormalizeEmail(email)
	if !ok {
		return false, errors.New("BOOTSTRAP_ADMIN_EMAIL is not an email address")
	}
	if _, err := s.Users.GetByEmail(ctx, email); err == nil {
		return false, nil
	} else if !errors.Is(err, shared.ErrNotFound) {
		return false, err
	}
	if err := validatePassword(password); err != nil {
		return false, err
	}
	hash, err := s.Passwords.Hash(password)
	if err != nil {
		return false, err
	}
	username, _, _ := strings.Cut(email, "@")
	u := &identitydomain.User{ID: "usr_" + uuid.NewString(), Email: email, Username: username, PasswordHash: hash,
		DisplayName: "Super Admin", Role: shared.RoleSuperAdmin, Language: "en", IsActive: true}
	return true, s.Users.Create(ctx, u)
}
