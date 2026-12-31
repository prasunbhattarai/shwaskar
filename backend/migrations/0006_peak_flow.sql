ALTER TABLE patients
    ADD COLUMN height_cm SMALLINT CHECK (height_cm BETWEEN 100 AND 220);

ALTER TABLE screenings
    ADD COLUMN pef_best_lpm      SMALLINT CHECK (pef_best_lpm BETWEEN 50 AND 900),
    ADD COLUMN pef_predicted_lpm SMALLINT CHECK (pef_predicted_lpm BETWEEN 50 AND 1000),
    ADD COLUMN pef_reference     VARCHAR(64),
    ADD CONSTRAINT screenings_pef_complete CHECK (
        (pef_predicted_lpm IS NULL) = (pef_reference IS NULL)
        AND (pef_predicted_lpm IS NULL OR pef_best_lpm IS NOT NULL));
