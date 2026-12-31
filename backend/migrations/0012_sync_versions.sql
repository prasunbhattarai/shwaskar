ALTER TABLE patients          ADD COLUMN version INT NOT NULL DEFAULT 1;
ALTER TABLE patient_documents ADD COLUMN version INT NOT NULL DEFAULT 1;

CREATE TABLE deleted_patients (
    id          UUID PRIMARY KEY,
    clinic_id   VARCHAR(64) NOT NULL REFERENCES clinics(id),
    deleted_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_deleted_patients_clinic ON deleted_patients(clinic_id, deleted_at);

INSERT INTO deleted_patients (id, clinic_id)
SELECT DISTINCT ON (a.entity_id) a.entity_id::uuid, a.clinic_id
FROM audit_logs a JOIN clinics c ON c.id = a.clinic_id
WHERE a.entity_type = 'patient' AND a.action = 'delete'
  AND a.entity_id ~* '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
  AND NOT EXISTS (SELECT 1 FROM patients p WHERE p.id::text = a.entity_id)
ORDER BY a.entity_id, a.created_at DESC;
