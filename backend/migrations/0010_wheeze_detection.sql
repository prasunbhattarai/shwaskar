ALTER TABLE ai_sound_predictions
    ADD COLUMN sound_model_version VARCHAR(64),
    ADD COLUMN wheeze_score        NUMERIC(5,4),
    ADD COLUMN wheeze_moments      JSONB;
