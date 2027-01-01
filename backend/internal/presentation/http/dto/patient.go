package dto

import (
	"time"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/common"
	"github.com/prasunbhattarai/shwaskar/backend/internal/application/patient"
	patientdomain "github.com/prasunbhattarai/shwaskar/backend/internal/domain/patient"
)

type PatientRequest struct {
	ID             string            `json:"id"`
	FullName       string            `json:"fullName"`
	DateOfBirth    time.Time         `json:"dateOfBirth"`
	DOBApproximate bool              `json:"dobApproximate"`
	Sex            patientdomain.Sex `json:"sex"`
	Village        string            `json:"village"`
	Phone          *string           `json:"phone"`
	HeightCm       *int              `json:"heightCm"`
	CreatedAt      time.Time         `json:"createdAt"`
	BaseVersion    *int              `json:"baseVersion"`
}

func (r PatientRequest) Input() patient.PatientInput {
	return patient.PatientInput{ID: r.ID, FullName: r.FullName, DateOfBirth: r.DateOfBirth,
		DOBApproximate: r.DOBApproximate, Sex: r.Sex, Village: r.Village, Phone: r.Phone, HeightCm: r.HeightCm,
		CreatedAt: r.CreatedAt, BaseVersion: r.BaseVersion}
}

type PatientResponse struct {
	ID             string            `json:"id"`
	ClinicID       string            `json:"clinicId"`
	FullName       string            `json:"fullName"`
	DateOfBirth    time.Time         `json:"dateOfBirth"`
	DOBApproximate bool              `json:"dobApproximate"`
	Sex            patientdomain.Sex `json:"sex"`
	Village        string            `json:"village"`
	Phone          *string           `json:"phone"`
	HeightCm       *int              `json:"heightCm"`
	CreatedBy      string            `json:"createdBy"`
	CreatedAt      time.Time         `json:"createdAt"`
	UpdatedAt      time.Time         `json:"updatedAt"`
	Version        int               `json:"version"`
}

func ToPatient(p *patientdomain.Patient) PatientResponse {
	return PatientResponse{ID: p.ID, ClinicID: p.ClinicID, FullName: p.FullName, DateOfBirth: p.DateOfBirth,
		DOBApproximate: p.DOBApproximate, Sex: p.Sex, Village: p.Village, Phone: p.Phone, HeightCm: p.HeightCm,
		CreatedBy: p.CreatedBy, CreatedAt: p.CreatedAt, UpdatedAt: p.UpdatedAt, Version: p.Version}
}

type PatientSummaryResponse struct {
	PatientResponse
	Age               int        `json:"age"`
	LastScreeningDate *time.Time `json:"lastScreeningDate"`
	LatestTier        *int       `json:"latestTier"`
	ReferralPending   bool       `json:"referralPending"`
	NeedsRescreen     bool       `json:"needsRescreen"`
}

func ToPatientSummaries(list []patientdomain.PatientSummary) []PatientSummaryResponse {
	out := make([]PatientSummaryResponse, len(list))
	for i, s := range list {
		out[i] = PatientSummaryResponse{PatientResponse: ToPatient(&s.Patient), Age: s.Age,
			LastScreeningDate: s.LastScreeningDate, LatestTier: s.LatestTier, ReferralPending: s.ReferralPending,
			NeedsRescreen: s.NeedsRescreen}
	}
	return out
}

type SaveResponse struct {
	ID       string    `json:"id"`
	Version  int       `json:"version,omitempty"`
	Created  bool      `json:"created"`
	Synced   bool      `json:"synced"`
	SyncedAt time.Time `json:"syncedAt"`
}

func ToSave(r *common.SaveResult) SaveResponse {
	return SaveResponse{ID: r.ID, Version: r.Version, Created: r.Created, Synced: r.Synced, SyncedAt: r.SyncedAt}
}
