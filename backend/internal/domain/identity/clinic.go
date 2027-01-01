package identity

import "time"

type Clinic struct {
	ID        string
	Name      string
	Code      string
	District  string
	Province  string
	CreatedAt time.Time
}
