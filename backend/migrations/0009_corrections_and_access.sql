ALTER TABLE users ADD COLUMN token_version INT NOT NULL DEFAULT 0;

ALTER TABLE referrals ADD COLUMN share_history BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE assessment_corrections (
    id                                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    referral_id                       UUID NOT NULL REFERENCES referrals(id) ON DELETE CASCADE,
    corrected_at                      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    corrected_by                      VARCHAR(64) NOT NULL REFERENCES users(id),
    reason                            TEXT NOT NULL CHECK (reason <> ''),
    previous_feedback_at              TIMESTAMPTZ,
    previous_specialist_name          VARCHAR(150),
    previous_diagnosis                TEXT,
    previous_basis                    TEXT,
    previous_notes                    TEXT,
    previous_agrees_with_screening    BOOLEAN,
    previous_quality_problem          BOOLEAN,
    previous_outcome                  VARCHAR(32),
    previous_spirometry_fev1_l        NUMERIC(4,2),
    previous_spirometry_fvc_l         NUMERIC(4,2),
    previous_spirometry_fev1_pct_pred SMALLINT,
    previous_spirometry_post_bd       BOOLEAN
);
CREATE INDEX idx_assessment_corrections_referral ON assessment_corrections(referral_id, corrected_at DESC);

UPDATE referrals SET status = 'underReview', feedback_at = NULL, updated_at = NOW()
WHERE outcome = 'referredPending' AND status = 'feedbackReceived';
