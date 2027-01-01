package dto

import (
	"time"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/identity"
	identitydomain "github.com/prasunbhattarai/shwaskar/backend/internal/domain/identity"
	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type LoginRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
	DeviceID string `json:"deviceId"`
}

type RefreshRequest struct {
	RefreshToken string `json:"refreshToken"`
}

type LanguageRequest struct {
	Language string `json:"language"`
}

type ChangePasswordRequest struct {
	CurrentPassword string `json:"currentPassword"`
	NewPassword     string `json:"newPassword"`
}

type ResetPasswordRequest struct {
	NewPassword string `json:"newPassword"`
}

type NewClinicRequest struct {
	ID       string `json:"id"`
	Name     string `json:"name"`
	Code     string `json:"code"`
	District string `json:"district"`
	Province string `json:"province"`
}

func (r NewClinicRequest) Input() identity.NewClinic {
	return identity.NewClinic{ID: r.ID, Name: r.Name, Code: r.Code, District: r.District, Province: r.Province}
}

type NewUserRequest struct {
	Email       string      `json:"email"`
	Username    string      `json:"username"`
	Password    string      `json:"password"`
	DisplayName string      `json:"displayName"`
	Role        shared.Role `json:"role"`
	ClinicID    string      `json:"clinicId"`
	Language    string      `json:"language"`
}

func (r NewUserRequest) Input() identity.NewUser {
	return identity.NewUser{Email: r.Email, Username: r.Username, Password: r.Password, DisplayName: r.DisplayName,
		Role: r.Role, ClinicID: r.ClinicID, Language: r.Language}
}

type TokensResponse struct {
	AccessToken  string `json:"accessToken"`
	RefreshToken string `json:"refreshToken"`
	ExpiresIn    int    `json:"expiresIn"`
}

func ToTokens(t *identity.Tokens) TokensResponse {
	return TokensResponse{AccessToken: t.AccessToken, RefreshToken: t.RefreshToken, ExpiresIn: t.ExpiresIn}
}

type ClinicResponse struct {
	ID        string    `json:"id"`
	Name      string    `json:"name"`
	Code      string    `json:"code"`
	District  string    `json:"district"`
	Province  string    `json:"province"`
	CreatedAt time.Time `json:"createdAt"`
}

func ToClinic(c *identitydomain.Clinic) *ClinicResponse {
	if c == nil {
		return nil
	}
	return &ClinicResponse{ID: c.ID, Name: c.Name, Code: c.Code, District: c.District, Province: c.Province,
		CreatedAt: c.CreatedAt}
}

func ToClinics(list []identitydomain.Clinic) []*ClinicResponse {
	out := make([]*ClinicResponse, len(list))
	for i := range list {
		out[i] = ToClinic(&list[i])
	}
	return out
}

type UserResponse struct {
	ID          string          `json:"id"`
	Email       string          `json:"email"`
	Username    string          `json:"username"`
	DisplayName string          `json:"displayName"`
	Role        shared.Role     `json:"role"`
	Language    string          `json:"language"`
	IsActive    bool            `json:"isActive"`
	Clinic      *ClinicResponse `json:"clinic"`
}

func ToUser(u *identity.UserView) UserResponse {
	return UserResponse{ID: u.ID, Email: u.Email, Username: u.Username, DisplayName: u.DisplayName, Role: u.Role,
		Language: u.Language, IsActive: u.IsActive, Clinic: ToClinic(u.Clinic)}
}

func ToUsers(list []identity.UserView) []UserResponse {
	out := make([]UserResponse, len(list))
	for i := range list {
		out[i] = ToUser(&list[i])
	}
	return out
}

type LoginResponse struct {
	User   UserResponse   `json:"user"`
	Tokens TokensResponse `json:"tokens"`
}

func ToLogin(l *identity.LoginResult) LoginResponse {
	return LoginResponse{User: ToUser(&l.User), Tokens: ToTokens(&l.Tokens)}
}
