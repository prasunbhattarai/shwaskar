CREATE TABLE screening_answers (
    screening_id  UUID         NOT NULL REFERENCES screenings(id) ON DELETE CASCADE,
    question_key  VARCHAR(100) NOT NULL,
    answer        TEXT         NOT NULL,
    PRIMARY KEY (screening_id, question_key)
);

INSERT INTO screening_answers (screening_id, question_key, answer)
SELECT s.id, a.key, a.value
FROM screenings s, jsonb_each_text(s.answers) AS a
WHERE a.value IS NOT NULL;

ALTER TABLE screenings DROP COLUMN answers;

UPDATE screenings
SET calculated_tier = COALESCE(calculated_tier, (triage ->> 'tier')::smallint)
WHERE triage ? 'tier';
UPDATE screenings SET triage = triage - 'tier';

ALTER TABLE screenings
    DROP COLUMN has_audio,
    DROP COLUMN needs_rescreen,
    DROP COLUMN clinic_id;

CREATE INDEX idx_screenings_updated ON screenings(updated_at);

ALTER TABLE referrals
    DROP COLUMN patient_id,
    DROP COLUMN clinic_id;

CREATE INDEX idx_referrals_screening ON referrals(screening_id);
CREATE INDEX idx_referrals_updated ON referrals(updated_at);

ALTER TABLE patient_documents DROP COLUMN clinic_id;

CREATE INDEX idx_documents_updated ON patient_documents(updated_at);

ALTER TABLE comparison_notes
    DROP COLUMN patient_id,
    DROP COLUMN author_name,
    DROP CONSTRAINT comparison_notes_screening_a_id_fkey,
    DROP CONSTRAINT comparison_notes_screening_b_id_fkey,
    ADD CONSTRAINT comparison_notes_screening_a_id_fkey
        FOREIGN KEY (screening_a_id) REFERENCES screenings(id) ON DELETE CASCADE,
    ADD CONSTRAINT comparison_notes_screening_b_id_fkey
        FOREIGN KEY (screening_b_id) REFERENCES screenings(id) ON DELETE CASCADE;

CREATE INDEX idx_comparison_notes_screening_a ON comparison_notes(screening_a_id);

ALTER TABLE reports DROP COLUMN patient_id;
