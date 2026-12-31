CREATE TABLE clinics (
    id          VARCHAR(64) PRIMARY KEY,
    name        VARCHAR(255) NOT NULL,
    code        VARCHAR(32)  NOT NULL UNIQUE,
    district    VARCHAR(100) NOT NULL,
    province    VARCHAR(100) NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE TYPE user_role AS ENUM ('health_worker', 'specialist', 'clinic_admin', 'super_admin');

CREATE TABLE users (
    id                    VARCHAR(64) PRIMARY KEY,
    clinic_id             VARCHAR(64) REFERENCES clinics(id),
    username              VARCHAR(64)  NOT NULL UNIQUE,
    password_hash         VARCHAR(255) NOT NULL,
    display_name          VARCHAR(150) NOT NULL,
    role                  user_role    NOT NULL DEFAULT 'health_worker',
    language              VARCHAR(8)   NOT NULL DEFAULT 'en',
    is_active             BOOLEAN      NOT NULL DEFAULT TRUE,
    failed_login_attempts INT          NOT NULL DEFAULT 0,
    locked_until          TIMESTAMPTZ,
    created_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT users_clinic_required CHECK (role = 'super_admin' OR clinic_id IS NOT NULL)
);

CREATE TABLE refresh_tokens (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash  VARCHAR(64) NOT NULL UNIQUE,
    device_id   VARCHAR(128) NOT NULL DEFAULT '',
    expires_at  TIMESTAMPTZ NOT NULL,
    revoked_at  TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_refresh_tokens_user ON refresh_tokens(user_id) WHERE revoked_at IS NULL;

CREATE TYPE sex_type AS ENUM ('female', 'male', 'other');

CREATE TABLE patients (
    id               UUID PRIMARY KEY,
    clinic_id        VARCHAR(64)  NOT NULL REFERENCES clinics(id),
    full_name        VARCHAR(255) NOT NULL,
    date_of_birth    DATE         NOT NULL,
    dob_approximate  BOOLEAN      NOT NULL DEFAULT FALSE,
    sex              sex_type     NOT NULL,
    village          VARCHAR(150) NOT NULL,
    phone            VARCHAR(32),
    created_by       VARCHAR(64)  NOT NULL REFERENCES users(id),
    created_at       TIMESTAMPTZ  NOT NULL,
    updated_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_patients_clinic_name ON patients(clinic_id, lower(full_name));
CREATE INDEX idx_patients_clinic_updated ON patients(clinic_id, updated_at);

CREATE TABLE screenings (
    id                 UUID PRIMARY KEY,
    patient_id         UUID         NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    clinic_id          VARCHAR(64)  NOT NULL REFERENCES clinics(id),
    started_at         TIMESTAMPTZ  NOT NULL,
    submitted_at       TIMESTAMPTZ,
    device_model       VARCHAR(128) NOT NULL,

    consent_given      BOOLEAN,
    consent_at         TIMESTAMPTZ,
    consent_version    VARCHAR(32),
    witness_name       VARCHAR(150),

    answers            JSONB NOT NULL DEFAULT '{}'::jsonb,
    clinical_note      TEXT,
    phone_quality_hint JSONB,

    override_reason    TEXT,
    override_at        TIMESTAMPTZ,
    override_by        VARCHAR(150),

    status             VARCHAR(32) NOT NULL DEFAULT 'awaiting_audio_upload',
    calculated_tier    SMALLINT CHECK (calculated_tier BETWEEN 1 AND 4),
    triage             JSONB NOT NULL DEFAULT '{}'::jsonb,
    needs_rescreen     BOOLEAN NOT NULL DEFAULT FALSE,
    has_audio          BOOLEAN NOT NULL DEFAULT FALSE,

    created_by         VARCHAR(64) NOT NULL REFERENCES users(id),
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_screenings_patient ON screenings(patient_id, started_at DESC);
CREATE INDEX idx_screenings_clinic_updated ON screenings(clinic_id, updated_at);
CREATE INDEX idx_screenings_tier ON screenings(calculated_tier);

CREATE TABLE audio_recordings (
    screening_id  UUID PRIMARY KEY REFERENCES screenings(id) ON DELETE CASCADE,
    storage_key   TEXT    NOT NULL,
    duration_ms   INT     NOT NULL,
    sample_rate   INT     NOT NULL,
    bit_depth     INT     NOT NULL,
    channels      INT     NOT NULL,
    checksum_md5  VARCHAR(32) NOT NULL,
    size_bytes    BIGINT  NOT NULL,
    uploaded_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE quality_assessments (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    screening_id   UUID NOT NULL REFERENCES screenings(id) ON DELETE CASCADE,
    rule_version   VARCHAR(32) NOT NULL,
    verdict        VARCHAR(16) NOT NULL CHECK (verdict IN ('pass', 'warning', 'poor')),
    overall_score  NUMERIC(4, 3) NOT NULL,
    checks         JSONB NOT NULL,
    evaluated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (screening_id, rule_version)
);

CREATE TABLE ai_sound_predictions (
    screening_id      UUID PRIMARY KEY REFERENCES screenings(id) ON DELETE CASCADE,
    model_version     VARCHAR(64)  NOT NULL,
    primary_finding   VARCHAR(128) NOT NULL,
    confidence        NUMERIC(4, 3) NOT NULL,
    wheeze_detected   BOOLEAN NOT NULL DEFAULT FALSE,
    rhonchi_detected  BOOLEAN NOT NULL DEFAULT FALSE,
    coarse_crackles   BOOLEAN NOT NULL DEFAULT FALSE,
    fine_crackles     BOOLEAN NOT NULL DEFAULT FALSE,
    raw_probabilities JSONB NOT NULL DEFAULT '{}'::jsonb,
    computed_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TYPE referral_status_enum AS ENUM (
    'created', 'waitingToSend', 'received', 'underReview', 'feedbackReceived'
);

CREATE TABLE referrals (
    id                     UUID PRIMARY KEY,
    screening_id           UUID NOT NULL REFERENCES screenings(id),
    patient_id             UUID NOT NULL REFERENCES patients(id),
    clinic_id              VARCHAR(64) NOT NULL REFERENCES clinics(id),
    hospital               VARCHAR(255) NOT NULL,
    notes                  TEXT,
    share_audio            BOOLEAN NOT NULL DEFAULT TRUE,
    share_answers          BOOLEAN NOT NULL DEFAULT TRUE,
    status                 referral_status_enum NOT NULL DEFAULT 'received',
    created_at             TIMESTAMPTZ NOT NULL,
    sent_at                TIMESTAMPTZ,
    received_at            TIMESTAMPTZ,
    reviewed_at            TIMESTAMPTZ,
    feedback_at            TIMESTAMPTZ,

    specialist_id          VARCHAR(64) REFERENCES users(id),
    specialist_name        VARCHAR(150),
    specialist_diagnosis   TEXT,
    specialist_basis       TEXT,
    specialist_notes       TEXT,
    agrees_with_screening  BOOLEAN,
    quality_problem        BOOLEAN,
    outcome                VARCHAR(32),

    created_by             VARCHAR(64) NOT NULL REFERENCES users(id),
    updated_at             TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_referrals_patient ON referrals(patient_id);
CREATE INDEX idx_referrals_status ON referrals(status);
CREATE INDEX idx_referrals_clinic_updated ON referrals(clinic_id, updated_at);

CREATE TYPE document_type_enum AS ENUM ('prescription', 'dischargeSummary', 'spirometry', 'other');
CREATE TYPE ocr_status_enum AS ENUM ('processing', 'readyForReview', 'verified', 'failed');

CREATE TABLE patient_documents (
    id                        UUID PRIMARY KEY,
    patient_id                UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    clinic_id                 VARCHAR(64) NOT NULL REFERENCES clinics(id),
    doc_type                  document_type_enum NOT NULL,
    storage_key               TEXT NOT NULL,
    content_type              VARCHAR(64) NOT NULL,
    ocr_status                ocr_status_enum NOT NULL DEFAULT 'processing',
    ocr_engine                VARCHAR(64) NOT NULL DEFAULT '',
    ocr_message               TEXT,
    extracted_fields          JSONB NOT NULL DEFAULT '{}'::jsonb,
    checked_against_original  BOOLEAN NOT NULL DEFAULT FALSE,
    verified_by               VARCHAR(64) REFERENCES users(id),
    verified_at               TIMESTAMPTZ,
    created_by                VARCHAR(64) NOT NULL REFERENCES users(id),
    created_at                TIMESTAMPTZ NOT NULL,
    updated_at                TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_documents_patient ON patient_documents(patient_id, created_at DESC);
CREATE INDEX idx_documents_clinic_updated ON patient_documents(clinic_id, updated_at);

CREATE TABLE comparison_notes (
    id              UUID PRIMARY KEY,
    patient_id      UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    screening_a_id  UUID NOT NULL REFERENCES screenings(id),
    screening_b_id  UUID NOT NULL REFERENCES screenings(id),
    note            TEXT NOT NULL,
    author_id       VARCHAR(64) NOT NULL REFERENCES users(id),
    author_name     VARCHAR(150) NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL,
    synced_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_comparison_notes_patient ON comparison_notes(patient_id);
CREATE INDEX idx_comparison_notes_synced ON comparison_notes(synced_at);

CREATE TABLE reports (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    screening_id  UUID NOT NULL REFERENCES screenings(id) ON DELETE CASCADE,
    patient_id    UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    version       INT  NOT NULL,
    content       JSONB NOT NULL,
    created_by    VARCHAR(64) NOT NULL REFERENCES users(id),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (screening_id, version)
);

CREATE TABLE audit_logs (
    id           BIGSERIAL PRIMARY KEY,
    user_id      VARCHAR(64),
    clinic_id    VARCHAR(64),
    entity_type  VARCHAR(64) NOT NULL,
    entity_id    VARCHAR(64) NOT NULL,
    action       VARCHAR(64) NOT NULL,
    metadata     JSONB NOT NULL DEFAULT '{}'::jsonb,
    ip_address   VARCHAR(64),
    user_agent   TEXT,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_audit_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX idx_audit_clinic_time ON audit_logs(clinic_id, created_at DESC);
