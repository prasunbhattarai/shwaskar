package shared

type Role string

const (
	RoleHealthWorker Role = "health_worker"
	RoleSpecialist   Role = "specialist"
	RoleClinicAdmin  Role = "clinic_admin"
	RoleSuperAdmin   Role = "super_admin"
)

func (r Role) Valid() bool {
	switch r {
	case RoleHealthWorker, RoleSpecialist, RoleClinicAdmin, RoleSuperAdmin:
		return true
	}
	return false
}

func (r Role) IsAdmin() bool { return r == RoleClinicAdmin || r == RoleSuperAdmin }

type Actor struct {
	UserID      string
	DisplayName string
	Role        Role
	ClinicID    string
	IP          string
	UserAgent   string
}

func (a Actor) CanAccessClinic(clinicID string) bool {
	return a.Role == RoleSuperAdmin || a.ClinicID == clinicID
}
