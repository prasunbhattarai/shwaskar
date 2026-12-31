ALTER TABLE ai_sound_predictions
    ALTER COLUMN wheeze_detected  DROP NOT NULL, ALTER COLUMN wheeze_detected  DROP DEFAULT,
    ALTER COLUMN rhonchi_detected DROP NOT NULL, ALTER COLUMN rhonchi_detected DROP DEFAULT,
    ALTER COLUMN coarse_crackles  DROP NOT NULL, ALTER COLUMN coarse_crackles  DROP DEFAULT,
    ALTER COLUMN fine_crackles    DROP NOT NULL, ALTER COLUMN fine_crackles    DROP DEFAULT;

UPDATE ai_sound_predictions SET wheeze_detected = NULL, rhonchi_detected = NULL,
    coarse_crackles = NULL, fine_crackles = NULL;
