CREATE TABLE ai_jobs (
    screening_id UUID        NOT NULL REFERENCES screenings(id) ON DELETE CASCADE,
    kind         VARCHAR(16) NOT NULL CHECK (kind IN ('predict', 'heatmap')),
    priority     SMALLINT    NOT NULL,
    status       VARCHAR(16) NOT NULL CHECK (status IN ('queued', 'running', 'done', 'failed')),
    generation   INTEGER     NOT NULL DEFAULT 1,
    attempts     INTEGER     NOT NULL DEFAULT 0,
    unusable     BOOLEAN     NOT NULL DEFAULT FALSE,
    message      TEXT,
    run_after    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (screening_id, kind)
);

CREATE INDEX ai_jobs_ready ON ai_jobs (priority, created_at) WHERE status = 'queued';

CREATE TABLE ai_heatmaps (
    screening_id  UUID PRIMARY KEY REFERENCES screenings(id) ON DELETE CASCADE,
    model_version VARCHAR(64) NOT NULL,
    data          JSONB       NOT NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
