ALTER TABLE screenings
    ADD COLUMN collection_mode VARCHAR(16)
        CHECK (collection_mode IN ('questions', 'recording', 'both'));
