ALTER TABLE screenings
    ADD COLUMN transcription_consent BOOLEAN,
    ADD COLUMN transcript            JSONB;

CREATE TABLE conversation_summaries (
    screening_id   UUID PRIMARY KEY REFERENCES screenings(id) ON DELETE CASCADE,
    status         VARCHAR(16) NOT NULL
                   CHECK (status IN ('pending', 'ready', 'failed', 'notAvailable', 'accepted')),
    summary        TEXT,
    history_items  JSONB NOT NULL DEFAULT '[]'::jsonb,
    flags          JSONB NOT NULL DEFAULT '[]'::jsonb,
    model          VARCHAR(128),
    prompt_version VARCHAR(32) NOT NULL,
    message        TEXT,
    accepted_text  TEXT,
    accepted_by    VARCHAR(64) REFERENCES users(id),
    accepted_at    TIMESTAMPTZ,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
