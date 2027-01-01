package identity

import (
	"context"
	"errors"
	"sync"
	"time"
	"unicode/utf8"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/common"
	identitydomain "github.com/prasunbhattarai/shwaskar/backend/internal/domain/identity"
	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

const (
	maxFailedLogins   = 5
	lockoutDuration   = 5 * time.Minute
	minPasswordLength = 8
)

type AuthService struct {
	Users      identitydomain.UserRepository
	Clinics    identitydomain.ClinicRepository
	Refresh    identitydomain.RefreshTokenRepository
	Tokens     shared.AccessTokens
	Passwords  shared.PasswordHasher
	RefreshTTL time.Duration
	Audit      *common.Auditor

	dummyOnce sync.Once
	dummyHash string
}

func (s *AuthService) spendCheckTime(password string) {
	s.dummyOnce.Do(func() { s.dummyHash, _ = s.Passwords.Hash("timing-equaliser") })
	_, _ = s.Passwords.Check(s.dummyHash, password)
}

type Tokens struct {
	AccessToken  string
	RefreshToken string
	ExpiresIn    int
}

type UserView struct {
	ID          string
	Email       string
	Username    string
	DisplayName string
	Role        shared.Role
	Language    string
	IsActive    bool
	Clinic      *identitydomain.Clinic
}

type LoginResult struct {
	User   UserView
	Tokens Tokens
}

func (s *AuthService) Login(ctx context.Context, email, password, deviceID string, actor shared.Actor) (*LoginResult, error) {
	email, valid := identitydomain.NormalizeEmail(email)
	if email == "" || password == "" {
		return nil, shared.NewInvalid("VALIDATION_FAILED", "Email and password are required.")
	}
	if !valid {
		return nil, shared.NewInvalid("VALIDATION_FAILED", "Enter a valid email address.")
	}
	invalid := shared.NewUnauthorized("INVALID_CREDENTIALS", "Wrong email or password.")

	u, err := s.Users.GetByEmail(ctx, email)
	if errors.Is(err, shared.ErrNotFound) {
		s.spendCheckTime(password)
		return nil, invalid
	}
	if err != nil {
		return nil, err
	}
	now := time.Now()
	if u.LockedUntil != nil && u.LockedUntil.After(now) {
		mins := int(u.LockedUntil.Sub(now).Minutes()) + 1
		return nil, &shared.Error{Kind: shared.KindTooManyRequests, Code: "ACCOUNT_LOCKED_OUT",
			Message: "Too many failed attempts. Try again later.", RetryAfterMinutes: mins}
	}
	ok, err := s.Passwords.Check(u.PasswordHash, password)
	if err != nil {
		return nil, err
	}
	if !ok {
		lockedUntil, err := s.Users.RecordFailedLogin(ctx, u.ID, maxFailedLogins, now.Add(lockoutDuration))
		if err != nil {
			return nil, err
		}
		actor.UserID = u.ID
		s.Audit.Record(ctx, actor, "user", u.ID, "login_failed", nil)
		if lockedUntil != nil {
			return nil, &shared.Error{Kind: shared.KindTooManyRequests, Code: "ACCOUNT_LOCKED_OUT",
				Message: "Too many failed attempts. Try again later.", RetryAfterMinutes: int(lockoutDuration.Minutes())}
		}
		return nil, invalid
	}
	if !u.IsActive {
		return nil, shared.NewForbidden("ACCOUNT_DEACTIVATED", "This account has been deactivated.")
	}
	if u.FailedLoginAttempts != 0 || u.LockedUntil != nil {
		if err := s.Users.ResetFailedLogins(ctx, u.ID); err != nil {
			return nil, err
		}
	}
	if u.TokenVersion, err = s.Refresh.StartSession(ctx, u.ID); err != nil {
		return nil, common.MapNotFound(err, "user")
	}
	tokens, err := s.issue(ctx, u, deviceID)
	if err != nil {
		return nil, err
	}
	view, err := s.view(ctx, u)
	if err != nil {
		return nil, err
	}
	actor.UserID = u.ID
	if u.ClinicID != nil {
		actor.ClinicID = *u.ClinicID
	}
	s.Audit.Record(ctx, actor, "user", u.ID, "login", map[string]any{"deviceId": deviceID})
	return &LoginResult{User: *view, Tokens: *tokens}, nil
}

func (s *AuthService) RefreshTokens(ctx context.Context, refreshToken string) (*Tokens, error) {
	invalid := shared.NewUnauthorized("INVALID_REFRESH_TOKEN", "Please sign in again.")
	if refreshToken == "" {
		return nil, invalid
	}
	t, err := s.Refresh.GetByHash(ctx, common.SHA256Hex(refreshToken))
	if errors.Is(err, shared.ErrNotFound) {
		return nil, invalid
	}
	if err != nil {
		return nil, err
	}
	u, err := s.Users.GetByID(ctx, t.UserID)
	if err != nil {
		return nil, common.MapNotFound(err, "user")
	}
	if t.TokenVersion != u.TokenVersion {
		if t.EndedByLogin {
			return nil, shared.NewUnauthorized("SIGNED_IN_ELSEWHERE", "This account was signed in on another device.")
		}
		return nil, invalid
	}
	if !u.IsActive {
		return nil, shared.NewForbidden("ACCOUNT_DEACTIVATED", "This account has been deactivated.")
	}
	if time.Now().After(t.ExpiresAt) {
		return nil, invalid
	}
	tokens, err := s.issueWith(u, t.DeviceID, func(next *identitydomain.RefreshToken) error {
		return s.Refresh.Rotate(ctx, t.ID, next)
	})
	if errors.Is(err, shared.ErrTokenReused) {
		if _, err := s.Refresh.RevokeAllForUser(ctx, t.UserID); err != nil {
			return nil, err
		}
		return nil, invalid
	}
	return tokens, err
}

func (s *AuthService) Logout(ctx context.Context, refreshToken string) error {
	t, err := s.Refresh.GetByHash(ctx, common.SHA256Hex(refreshToken))
	if errors.Is(err, shared.ErrNotFound) {
		return nil
	}
	if err != nil {
		return err
	}
	return s.Refresh.Revoke(ctx, t.ID)
}

func (s *AuthService) ChangePassword(ctx context.Context, actor shared.Actor, current, next, deviceID string) (*Tokens, error) {
	if err := validatePassword(next); err != nil {
		return nil, err
	}
	u, err := s.Users.GetByID(ctx, actor.UserID)
	if err != nil {
		return nil, common.MapNotFound(err, "user")
	}
	ok, err := s.Passwords.Check(u.PasswordHash, current)
	if err != nil {
		return nil, err
	}
	if !ok {
		return nil, shared.NewInvalid("WRONG_CURRENT_PASSWORD", "The current password is not correct.",
			shared.FieldIssue{Field: "currentPassword", Issue: "does not match"})
	}
	if current == next {
		return nil, shared.NewInvalid("PASSWORD_UNCHANGED", "The new password must differ from the current one.",
			shared.FieldIssue{Field: "newPassword", Issue: "same as current password"})
	}
	hash, err := s.Passwords.Hash(next)
	if err != nil {
		return nil, err
	}
	if err := s.Users.SetPassword(ctx, u.ID, hash); err != nil {
		return nil, err
	}
	if u.TokenVersion, err = s.Refresh.RevokeAllForUser(ctx, u.ID); err != nil {
		return nil, err
	}
	s.Audit.Record(ctx, actor, "user", u.ID, "password_changed", nil)
	return s.issue(ctx, u, deviceID)
}

func (s *AuthService) Me(ctx context.Context, actor shared.Actor) (*UserView, error) {
	u, err := s.Users.GetByID(ctx, actor.UserID)
	if err != nil {
		return nil, common.MapNotFound(err, "user")
	}
	return s.view(ctx, u)
}

func (s *AuthService) SetLanguage(ctx context.Context, actor shared.Actor, lang string) (*UserView, error) {
	if lang != "en" && lang != "ne" {
		return nil, shared.NewInvalid("VALIDATION_FAILED", "Language must be 'en' or 'ne'.",
			shared.FieldIssue{Field: "language", Issue: "must be en or ne"})
	}
	u, err := s.Users.GetByID(ctx, actor.UserID)
	if err != nil {
		return nil, common.MapNotFound(err, "user")
	}
	if err := s.Users.SetLanguage(ctx, u.ID, lang); err != nil {
		return nil, err
	}
	u.Language = lang
	return s.view(ctx, u)
}

func (s *AuthService) Authenticate(ctx context.Context, accessToken string) (shared.Actor, error) {
	unauth := shared.NewUnauthorized("UNAUTHORIZED", "Missing or expired access token.")
	claims, err := s.Tokens.Verify(accessToken)
	if err != nil {
		return shared.Actor{}, unauth
	}
	u, err := s.Users.GetByID(ctx, claims.UserID)
	if errors.Is(err, shared.ErrNotFound) {
		return shared.Actor{}, unauth
	}
	if err != nil {
		return shared.Actor{}, err
	}
	if !u.IsActive {
		return shared.Actor{}, shared.NewForbidden("ACCOUNT_DEACTIVATED", "This account has been deactivated.")
	}
	if claims.Version != u.TokenVersion {
		return shared.Actor{}, unauth
	}
	a := shared.Actor{UserID: u.ID, DisplayName: u.DisplayName, Role: u.Role}
	if u.ClinicID != nil {
		a.ClinicID = *u.ClinicID
	}
	return a, nil
}

func (s *AuthService) issue(ctx context.Context, u *identitydomain.User, deviceID string) (*Tokens, error) {
	return s.issueWith(u, deviceID, func(t *identitydomain.RefreshToken) error { return s.Refresh.Create(ctx, t) })
}

func (s *AuthService) issueWith(u *identitydomain.User, deviceID string, save func(*identitydomain.RefreshToken) error) (*Tokens, error) {
	clinicID := ""
	if u.ClinicID != nil {
		clinicID = *u.ClinicID
	}
	access, err := s.Tokens.Issue(shared.AccessClaims{UserID: u.ID, Role: u.Role, ClinicID: clinicID,
		Name: u.DisplayName, Version: u.TokenVersion})
	if err != nil {
		return nil, err
	}
	raw, err := common.RandomToken(32)
	if err != nil {
		return nil, err
	}
	rt := &identitydomain.RefreshToken{
		UserID:       u.ID,
		TokenHash:    common.SHA256Hex(raw),
		DeviceID:     truncate(deviceID, 128),
		ExpiresAt:    time.Now().Add(s.RefreshTTL),
		TokenVersion: u.TokenVersion,
	}
	if err := save(rt); errors.Is(err, shared.ErrNotFound) {
		return nil, shared.NewUnauthorized("UNAUTHORIZED", "Please sign in again.")
	} else if err != nil {
		return nil, err
	}
	return &Tokens{AccessToken: access, RefreshToken: raw, ExpiresIn: int(s.Tokens.TTL().Seconds())}, nil
}

func (s *AuthService) view(ctx context.Context, u *identitydomain.User) (*UserView, error) {
	return userView(ctx, s.Clinics, u)
}

func userView(ctx context.Context, clinics identitydomain.ClinicRepository, u *identitydomain.User) (*UserView, error) {
	v := &UserView{ID: u.ID, Email: u.Email, Username: u.Username, DisplayName: u.DisplayName, Role: u.Role,
		Language: u.Language, IsActive: u.IsActive}
	if u.ClinicID != nil {
		c, err := clinics.Get(ctx, *u.ClinicID)
		if err != nil {
			return nil, common.MapNotFound(err, "clinic")
		}
		v.Clinic = c
	}
	return v, nil
}

func validatePassword(p string) error {
	if len([]rune(p)) < minPasswordLength {
		return shared.NewInvalid("WEAK_PASSWORD", "The password must be at least 8 characters.",
			shared.FieldIssue{Field: "newPassword", Issue: "at least 8 characters"})
	}
	return nil
}

func truncate(s string, n int) string {
	if len(s) <= n {
		return s
	}
	for n > 0 && !utf8.RuneStart(s[n]) {
		n--
	}
	return s[:n]
}
