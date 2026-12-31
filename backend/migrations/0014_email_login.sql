ALTER TABLE users ADD COLUMN email VARCHAR(254);

UPDATE users SET email = lower(CASE
    WHEN username ~ '^[^\s@]+@[^\s@]+\.[^\s@]+$' THEN username
    ELSE regexp_replace(username, '[^a-zA-Z0-9._-]', '-', 'g') || '@shwaskar.local' END);

ALTER TABLE users
    ALTER COLUMN email SET NOT NULL,
    ADD CONSTRAINT users_email_key UNIQUE (email),
    ADD CONSTRAINT users_email_format CHECK (email = lower(email) AND email ~ '^[^\s@]+@[^\s@]+\.[^\s@]+$');
