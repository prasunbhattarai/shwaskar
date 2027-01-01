package controller

import (
	"log/slog"
	"net/http"
	"strconv"
	"strings"

	"github.com/go-chi/chi/v5"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/patient"
	patientdomain "github.com/prasunbhattarai/shwaskar/backend/internal/domain/patient"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/dto"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/middleware"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/response"
)

type Patient struct {
	Patients *patient.PatientService
	Log      *slog.Logger
}

func (c *Patient) ListPatients(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query()
	f := patientdomain.PatientFilter{Search: q.Get("search"), Page: queryInt(r, "page", 1), Limit: queryInt(r, "limit", 50)}
	for _, t := range strings.Split(q.Get("tier"), ",") {
		if n, err := strconv.Atoi(strings.TrimSpace(t)); err == nil {
			f.Tiers = append(f.Tiers, n)
		}
	}
	list, total, err := c.Patients.List(r.Context(), middleware.Actor(r.Context()), f)
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.Page(w, r, http.StatusOK, map[string]any{"patients": dto.ToPatientSummaries(list)},
		response.NewPagination(f.Page, f.Limit, total))
}

func (c *Patient) SavePatient(w http.ResponseWriter, r *http.Request) {
	var in dto.PatientRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	c.save(w, r, in)
}

func (c *Patient) UpdatePatient(w http.ResponseWriter, r *http.Request) {
	var in dto.PatientRequest
	if err := decodeJSON(w, r, &in); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	in.ID = chi.URLParam(r, "id")
	c.save(w, r, in)
}

func (c *Patient) save(w http.ResponseWriter, r *http.Request, in dto.PatientRequest) {
	res, err := c.Patients.Save(r.Context(), middleware.Actor(r.Context()), in.Input())
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	status := http.StatusOK
	if res.Created {
		status = http.StatusCreated
	}
	response.JSON(w, r, status, dto.ToSave(res))
}

func (c *Patient) GetPatient(w http.ResponseWriter, r *http.Request) {
	p, err := c.Patients.Get(r.Context(), middleware.Actor(r.Context()), chi.URLParam(r, "id"))
	if err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	response.JSON(w, r, http.StatusOK, dto.ToPatient(p))
}

func (c *Patient) DeletePatient(w http.ResponseWriter, r *http.Request) {
	if err := c.Patients.Delete(r.Context(), middleware.Actor(r.Context()), chi.URLParam(r, "id")); err != nil {
		response.Error(w, r, c.Log, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
