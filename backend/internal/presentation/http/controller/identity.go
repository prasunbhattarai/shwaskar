package controller

import (
	"log/slog"
	"net/http"

	"github.com/go-chi/chi/v5"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/identity"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/dto"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/middleware"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/response"
)

type Identity struct {
	Auth  *identity.AuthService
	Admin *identity.AdminService
	Log   *slog.Logger
}

func (c *Identity) Login(w http.ResponseWriter, r *http.Request) {
	var in dto.LoginRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	if in.DeviceID == "" {
		in.DeviceID = r.Header.Get("X-Device-ID")
	}
	res, err := c.Auth.Login(r.Context(), in.Email, in.Password, in.DeviceID, middleware.AnonymousActor(r))
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, dto.ToLogin(res))
}

func (c *Identity) Refresh(w http.ResponseWriter, r *http.Request) {
	var in dto.RefreshRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	res, err := c.Auth.RefreshTokens(r.Context(), in.RefreshToken)
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, map[string]any{"tokens": dto.ToTokens(res)})
}

func (c *Identity) Logout(w http.ResponseWriter, r *http.Request) {
	var in dto.RefreshRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	if err := c.Auth.Logout(r.Context(), in.RefreshToken); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, map[string]bool{"loggedOut": true})
}

func (c *Identity) Me(w http.ResponseWriter, r *http.Request) {
	res, err := c.Auth.Me(r.Context(), middleware.Actor(r.Context()))
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, map[string]any{"user": dto.ToUser(res)})
}

func (c *Identity) UpdateMe(w http.ResponseWriter, r *http.Request) {
	var in dto.LanguageRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	res, err := c.Auth.SetLanguage(r.Context(), middleware.Actor(r.Context()), in.Language)
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, map[string]any{"user": dto.ToUser(res)})
}

func (c *Identity) ChangePassword(w http.ResponseWriter, r *http.Request) {
	var in dto.ChangePasswordRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	res, err := c.Auth.ChangePassword(r.Context(), middleware.Actor(r.Context()),
		in.CurrentPassword, in.NewPassword, r.Header.Get("X-Device-ID"))
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, map[string]any{"tokens": dto.ToTokens(res)})
}

func (c *Identity) ListClinics(w http.ResponseWriter, r *http.Request) {
	res, err := c.Admin.ListClinics(r.Context(), middleware.Actor(r.Context()))
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, map[string]any{"clinics": dto.ToClinics(res)})
}

func (c *Identity) CreateClinic(w http.ResponseWriter, r *http.Request) {
	var in dto.NewClinicRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	res, err := c.Admin.CreateClinic(r.Context(), middleware.Actor(r.Context()), in.Input())
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusCreated, dto.ToClinic(res))
}

func (c *Identity) ListUsers(w http.ResponseWriter, r *http.Request) {
	res, err := c.Admin.ListUsers(r.Context(), middleware.Actor(r.Context()), r.URL.Query().Get("clinicId"))
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, map[string]any{"users": dto.ToUsers(res)})
}

func (c *Identity) CreateUser(w http.ResponseWriter, r *http.Request) {
	var in dto.NewUserRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	res, err := c.Admin.CreateUser(r.Context(), middleware.Actor(r.Context()), in.Input())
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusCreated, map[string]any{"user": dto.ToUser(res)})
}

func (c *Identity) SetUserActive(active bool) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		res, err := c.Admin.SetActive(r.Context(), middleware.Actor(r.Context()), chi.URLParam(r, "id"), active)
		if err != nil {
			response.Error(w, r, c.Log, err)
			return
		}
		response.JSON(w, r, http.StatusOK, map[string]any{"user": dto.ToUser(res)})
	}
}

func (c *Identity) ResetPassword(w http.ResponseWriter, r *http.Request) {
	var in dto.ResetPasswordRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	if err := c.Admin.ResetPassword(r.Context(), middleware.Actor(r.Context()), chi.URLParam(r, "id"), in.NewPassword); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, map[string]bool{"passwordReset": true})
}

func (c *Identity) RevokeTokens(w http.ResponseWriter, r *http.Request) {
	if err := c.Admin.RevokeTokens(r.Context(), middleware.Actor(r.Context()), chi.URLParam(r, "id")); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, map[string]bool{"tokensRevoked": true})
}
