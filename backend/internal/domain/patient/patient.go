package patient

import "time"

type Sex string

const (
	SexFemale Sex = "female"
	SexMale   Sex = "male"
	SexOther  Sex = "other"
)

func (s Sex) Valid() bool { return s == SexFemale || s == SexMale || s == SexOther }

type Patient struct {
	ID             string
	ClinicID       string
	FullName       string
	DateOfBirth    time.Time
	DOBApproximate bool
	Sex            Sex
	Village        string
	Phone          *string
	HeightCm       *int
	CreatedBy      string
	CreatedAt      time.Time
	UpdatedAt      time.Time
	Version        int
}

type PatientSummary struct {
	Patient
	Age               int
	LastScreeningDate *time.Time
	LatestTier        *int
	ReferralPending   bool
	NeedsRescreen     bool
}

type PatientFilter struct {
	ClinicID string
	Search   string
	Tiers    []int
	Page     int
	Limit    int
}

func AgeOn(dob, now time.Time) int {
	age := now.Year() - dob.Year()
	if now.Month() < dob.Month() || (now.Month() == dob.Month() && now.Day() < dob.Day()) {
		age--
	}
	return age
}
