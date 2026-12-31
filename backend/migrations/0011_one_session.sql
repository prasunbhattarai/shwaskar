ALTER TABLE refresh_tokens
    ADD COLUMN token_version  INT     NOT NULL DEFAULT 0,
    ADD COLUMN ended_by_login BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE refresh_tokens ALTER COLUMN token_version DROP DEFAULT;

UPDATE users SET token_version = token_version + 1;
UPDATE refresh_tokens SET revoked_at = NOW() WHERE revoked_at IS NULL;
