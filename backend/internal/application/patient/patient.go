package patient

import (
	"context"
	"fmt"
	"log/slog"
	"strings"
	"time"

	"github.com/prasunbhattarai/shwaskar/backend/internal/application/common"
	patientdomain "github.com/prasunbhattarai/shwaskar/backend/internal/domain/patient"
	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
)

type PatientService struct {
	Patients patientdomain.PatientRepository
	Files    shared.FileStore
	Audit    *common.Auditor
	Log      *slog.Logger
}

type PatientInput struct {
	ID             string
	FullName       string
	DateOfBirth    time.Time
	DOBApproximate bool
	Sex            patientdomain.Sex
	Village        string
	Phone          *string
	HeightCm       *int
	CreatedAt      time.Time
	BaseVersion    *int
}

func (in *PatientInput) normalise() {
	in.ID = strings.ToLower(strings.TrimSpace(in.ID))
	in.FullName = strings.Join(strings.Fields(in.FullName), " ")
	in.Village = strings.TrimSpace(in.Village)
	in.Phone = common.Clean(in.Phone)
	d := in.DateOfBirth.UTC()
	in.DateOfBirth = time.Date(d.Year(), d.Month(), d.Day(), 0, 0, 0, 0, time.UTC)
}

func (in *PatientInput) validate() error {
	var v shared.Validator
	v.Check(common.IsUUID(in.ID), "id", "must be a client-generated UUID")
	v.Check(in.FullName != "" && len(in.FullName) <= 255, "fullName", "required, at most 255 characters")
	v.Check(!in.DateOfBirth.IsZero() && in.DateOfBirth.Year() >= 1900 && common.NotInFuture(in.DateOfBirth),
		"dateOfBirth", "required, not in the future")
	v.Check(in.Sex.Valid(), "sex", "must be female, male or other")
	v.Check(in.Village != "" && len(in.Village) <= 150, "village", "required, at most 150 characters")
	v.Check(in.Phone == nil || len(*in.Phone) <= 32, "phone", "at most 32 characters")
	v.Check(in.HeightCm == nil || (*in.HeightCm >= 100 && *in.HeightCm <= 220), "heightCm", "must be 100 to 220")
	v.Check(common.NotInFuture(in.CreatedAt), "createdAt", "must not be in the future")
	return v.Err()
}

func (s *PatientService) Save(ctx context.Context, actor shared.Actor, in PatientInput) (*common.SaveResult, error) {
	if err := common.RequireRole(actor, common.ClinicStaff...); err != nil {
		return nil, err
	}
	in.normalise()
	if err := in.validate(); err != nil {
		return nil, err
	}
	for range 5 {
		res, err := s.trySave(ctx, actor, in)
		if err != shared.ErrNotFound {
			return res, err
		}
	}
	return nil, fmt.Errorf("patient %s kept changing while it was saved", in.ID)
}

func (s *PatientService) trySave(ctx context.Context, actor shared.Actor, in PatientInput) (*common.SaveResult, error) {
	existing, err := s.Patients.Get(ctx, in.ID)
	if err == shared.ErrNotFound {
		return s.create(ctx, actor, in)
	} else if err != nil {
		return nil, err
	}
	if !actor.CanAccessClinic(existing.ClinicID) {
		return nil, shared.NewForbidden("FORBIDDEN", "This patient belongs to another clinic.")
	}
	if in.HeightCm == nil {
		in.HeightCm = existing.HeightCm
	}
	if changed := patientChanges(existing, &in); len(changed) > 0 {
		if in.BaseVersion != nil && max(*in.BaseVersion, 1) != existing.Version {
			return nil, versionConflict()
		}
		existing.FullName, existing.DateOfBirth, existing.DOBApproximate = in.FullName, in.DateOfBirth, in.DOBApproximate
		existing.Sex, existing.Village, existing.Phone = in.Sex, in.Village, in.Phone
		existing.HeightCm = in.HeightCm
		if err := s.Patients.Update(ctx, existing); err != nil {
			return nil, err
		}
		s.Audit.Record(ctx, actor, "patient", existing.ID, "update", map[string]any{"changedFields": changed})
	}
	return &common.SaveResult{ID: existing.ID, Version: existing.Version, Synced: true, SyncedAt: time.Now().UTC()}, nil
}

func (s *PatientService) create(ctx context.Context, actor shared.Actor, in PatientInput) (*common.SaveResult, error) {
	if actor.ClinicID == "" {
		return nil, shared.NewForbidden("NO_CLINIC", "Only clinic staff can register patients.")
	}
	p := &patientdomain.Patient{
		ID: in.ID, ClinicID: actor.ClinicID, FullName: in.FullName, DateOfBirth: in.DateOfBirth,
		DOBApproximate: in.DOBApproximate, Sex: in.Sex, Village: in.Village, Phone: in.Phone, HeightCm: in.HeightCm,
		CreatedBy: actor.UserID, CreatedAt: common.OrNow(in.CreatedAt),
	}
	created, err := s.Patients.Insert(ctx, p)
	if err != nil {
		return nil, err
	}
	if !created {
		deleted, err := s.Patients.IsDeleted(ctx, in.ID)
		if err != nil {
			return nil, err
		}
		if deleted {
			return nil, shared.NewConflict("PATIENT_DELETED", "This patient was deleted.")
		}
		return nil, shared.ErrNotFound
	}
	s.Audit.Record(ctx, actor, "patient", p.ID, "create", nil)
	return &common.SaveResult{ID: p.ID, Version: 1, Created: true, Synced: true, SyncedAt: time.Now().UTC()}, nil
}

func versionConflict() error {
	return shared.NewConflict("VERSION_CONFLICT", "This record was changed on another device.")
}

func patientChanges(p *patientdomain.Patient, in *PatientInput) []string {
	var out []string
	add := func(cond bool, field string) {
		if cond {
			out = append(out, field)
		}
	}
	add(p.FullName != in.FullName, "fullName")
	add(!p.DateOfBirth.Equal(in.DateOfBirth), "dateOfBirth")
	add(p.DOBApproximate != in.DOBApproximate, "dobApproximate")
	add(p.Sex != in.Sex, "sex")
	add(p.Village != in.Village, "village")
	add((p.Phone == nil) != (in.Phone == nil) || (p.Phone != nil && *p.Phone != *in.Phone), "phone")
	add((p.HeightCm == nil) != (in.HeightCm == nil) || (p.HeightCm != nil && *p.HeightCm != *in.HeightCm), "heightCm")
	return out
}

func (s *PatientService) Get(ctx context.Context, actor shared.Actor, id string) (*patientdomain.Patient, error) {
	if err := common.RequireRole(actor, common.ClinicStaff...); err != nil {
		return nil, err
	}
	if !common.IsUUID(id) {
		return nil, shared.NewNotFound("patient")
	}
	p, err := s.Patients.Get(ctx, strings.ToLower(id))
	if err != nil {
		return nil, common.MapNotFound(err, "patient")
	}
	if !actor.CanAccessClinic(p.ClinicID) {
		return nil, shared.NewForbidden("FORBIDDEN", "This patient belongs to another clinic.")
	}
	s.Audit.Record(ctx, actor, "patient", p.ID, "view", nil)
	return p, nil
}

func (s *PatientService) List(ctx context.Context, actor shared.Actor, f patientdomain.PatientFilter) ([]patientdomain.PatientSummary, int, error) {
	if err := common.RequireRole(actor, common.ClinicStaff...); err != nil {
		return nil, 0, err
	}
	if actor.Role != shared.RoleSuperAdmin {
		f.ClinicID = actor.ClinicID
	}
	list, total, err := s.Patients.List(ctx, f)
	if list == nil {
		list = []patientdomain.PatientSummary{}
	}
	return list, total, err
}

func (s *PatientService) Delete(ctx context.Context, actor shared.Actor, id string) error {
	if err := common.RequireRole(actor, common.ClinicStaff...); err != nil {
		return err
	}
	if !common.IsUUID(id) {
		return shared.NewNotFound("patient")
	}
	id = strings.ToLower(id)
	p, err := s.Patients.Get(ctx, id)
	if err != nil {
		return common.MapNotFound(err, "patient")
	}
	if !actor.CanAccessClinic(p.ClinicID) {
		return shared.NewForbidden("FORBIDDEN", "This patient belongs to another clinic.")
	}
	keys, err := s.Patients.Delete(ctx, id)
	if err != nil {
		return common.MapNotFound(err, "patient")
	}
	if s.Files != nil {
		for _, key := range keys {
			if err := s.Files.Delete(ctx, key); err != nil && s.Log != nil {
				s.Log.Error("delete patient file", "patient", id, "key", key, "err", err)
			}
		}
	}
	s.Audit.Record(ctx, actor, "patient", id, "delete", map[string]any{"files": len(keys)})
	return nil
}
