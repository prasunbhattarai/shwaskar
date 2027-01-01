package response

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"log/slog"
	"net/http"
	"strconv"
	"time"

	"github.com/go-chi/chi/v5/middleware"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

const ChecksumHeader = "X-Content-SHA256"

type Pagination struct {
	Page         int `json:"page"`
	Limit        int `json:"limit"`
	TotalRecords int `json:"totalRecords"`
	TotalPages   int `json:"totalPages"`
}

type FieldIssue struct {
	Field string `json:"field"`
	Issue string `json:"issue"`
}

type meta struct {
	RequestID  string      `json:"requestId"`
	Timestamp  time.Time   `json:"timestamp"`
	Pagination *Pagination `json:"pagination,omitempty"`
}

type successEnvelope struct {
	Success bool `json:"success"`
	Data    any  `json:"data"`
	Meta    meta `json:"meta"`
}

type errorBody struct {
	Code              string       `json:"code"`
	Message           string       `json:"message"`
	Details           []FieldIssue `json:"details,omitempty"`
	RetryAfterMinutes int          `json:"retryAfterMinutes,omitempty"`
	RequestID         string       `json:"requestId"`
	Timestamp         time.Time    `json:"timestamp"`
}

type errorEnvelope struct {
	Success bool      `json:"success"`
	Error   errorBody `json:"error"`
}

func JSON(w http.ResponseWriter, r *http.Request, status int, data any) {
	Page(w, r, status, data, nil)
}

func Page(w http.ResponseWriter, r *http.Request, status int, data any, p *Pagination) {
	send(w, status, successEnvelope{
		Success: true,
		Data:    data,
		Meta:    meta{RequestID: middleware.GetReqID(r.Context()), Timestamp: time.Now().UTC(), Pagination: p},
	})
}

func NewPagination(page, limit, total int) *Pagination {
	if limit <= 0 || limit > 200 {
		limit = 50
	}
	if page <= 0 {
		page = 1
	}
	return &Pagination{Page: page, Limit: limit, TotalRecords: total, TotalPages: (total + limit - 1) / limit}
}

var statusByKind = map[shared.ErrorKind]int{
	shared.KindInvalid:         http.StatusUnprocessableEntity,
	shared.KindUnauthorized:    http.StatusUnauthorized,
	shared.KindForbidden:       http.StatusForbidden,
	shared.KindNotFound:        http.StatusNotFound,
	shared.KindConflict:        http.StatusConflict,
	shared.KindTooManyRequests: http.StatusTooManyRequests,
}

func Error(w http.ResponseWriter, r *http.Request, log *slog.Logger, err error) {
	body := errorBody{RequestID: middleware.GetReqID(r.Context()), Timestamp: time.Now().UTC()}
	status := http.StatusInternalServerError
	if de, ok := shared.AsError(err); ok {
		status = statusByKind[de.Kind]
		body.Code, body.Message, body.RetryAfterMinutes = de.Code, de.Message, de.RetryAfterMinutes
		for _, d := range de.Details {
			body.Details = append(body.Details, FieldIssue{Field: d.Field, Issue: d.Issue})
		}
		if de.RetryAfterMinutes > 0 {
			w.Header().Set("Retry-After", strconv.Itoa(de.RetryAfterMinutes*60))
		}
	} else {
		log.Error("request failed", "err", err, "method", r.Method, "path", r.URL.Path, "requestId", body.RequestID)
		body.Code, body.Message = "INTERNAL_ERROR", "Something went wrong on the server."
	}
	send(w, status, errorEnvelope{Error: body})
}

func RouteNotFound(log *slog.Logger) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		Error(w, r, log, &shared.Error{Kind: shared.KindNotFound, Code: "ROUTE_NOT_FOUND", Message: "No such endpoint."})
	}
}

func send(w http.ResponseWriter, status int, body any) {
	b, err := json.Marshal(body)
	if err != nil {
		http.Error(w, "response could not be encoded", http.StatusInternalServerError)
		return
	}
	sum := sha256.Sum256(b)
	w.Header().Set(ChecksumHeader, hex.EncodeToString(sum[:]))
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_, _ = w.Write(b)
}
