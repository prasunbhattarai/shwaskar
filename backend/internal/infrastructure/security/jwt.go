package security

import (
	"errors"
	"fmt"
	"time"

	"github.com/golang-jwt/jwt/v5"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type jwtClaims struct {
	Role     string `json:"role"`
	ClinicID string `json:"clinicId,omitempty"`
	Name     string `json:"name"`
	Version  int    `json:"ver,omitempty"`
	jwt.RegisteredClaims
}

type TokenIssuer struct {
	secret []byte
	ttl    time.Duration
}

const issuer = "shwaskar-api"

func NewTokenIssuer(secret string, ttl time.Duration) *TokenIssuer {
	return &TokenIssuer{secret: []byte(secret), ttl: ttl}
}

func (t *TokenIssuer) TTL() time.Duration { return t.ttl }

func (t *TokenIssuer) Issue(c shared.AccessClaims) (string, error) {
	now := time.Now()
	claims := jwtClaims{
		Role:     string(c.Role),
		ClinicID: c.ClinicID,
		Name:     c.Name,
		Version:  c.Version,
		RegisteredClaims: jwt.RegisteredClaims{
			Subject:   c.UserID,
			Issuer:    issuer,
			IssuedAt:  jwt.NewNumericDate(now),
			ExpiresAt: jwt.NewNumericDate(now.Add(t.ttl)),
		},
	}
	return jwt.NewWithClaims(jwt.SigningMethodHS256, claims).SignedString(t.secret)
}

func (t *TokenIssuer) Verify(token string) (*shared.AccessClaims, error) {
	claims := &jwtClaims{}
	_, err := jwt.ParseWithClaims(token, claims, func(tok *jwt.Token) (any, error) {
		return t.secret, nil
	}, jwt.WithValidMethods([]string{jwt.SigningMethodHS256.Alg()}), jwt.WithIssuer(issuer))
	if err != nil {
		return nil, fmt.Errorf("invalid token: %w", err)
	}
	if claims.Subject == "" {
		return nil, errors.New("invalid token: missing subject")
	}
	return &shared.AccessClaims{UserID: claims.Subject, Role: shared.Role(claims.Role), ClinicID: claims.ClinicID,
		Name: claims.Name, Version: claims.Version}, nil
}
