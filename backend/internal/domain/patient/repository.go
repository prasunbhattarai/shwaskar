package patient

import "context"

type PatientRepository interface {
	Insert(ctx context.Context, p *Patient) (bool, error)
	Update(ctx context.Context, p *Patient) error
	IsDeleted(ctx context.Context, id string) (bool, error)
	Get(ctx context.Context, id string) (*Patient, error)
	List(ctx context.Context, f PatientFilter) ([]PatientSummary, int, error)
	Delete(ctx context.Context, id string) ([]string, error)
}
