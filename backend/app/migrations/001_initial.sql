CREATE TABLE profiles (
    user_id text NOT NULL,
    profile_id text NOT NULL,
    data jsonb NOT NULL,
    PRIMARY KEY (user_id, profile_id)
);
CREATE TABLE consents (
    user_id text NOT NULL,
    version text NOT NULL,
    data jsonb NOT NULL,
    PRIMARY KEY (user_id, version)
);
CREATE TABLE scans (
    user_id text NOT NULL,
    scan_id text NOT NULL,
    created_at timestamptz NOT NULL,
    expires_at timestamptz NOT NULL,
    data jsonb NOT NULL,
    PRIMARY KEY (user_id, scan_id)
);
CREATE INDEX scans_user_history ON scans (user_id, created_at DESC, scan_id DESC);
CREATE INDEX scans_expiry ON scans (expires_at);
CREATE TABLE feedback (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id text NOT NULL,
    scan_id text NOT NULL,
    data jsonb NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (user_id, scan_id) REFERENCES scans (user_id, scan_id) ON DELETE CASCADE
);
CREATE INDEX feedback_user ON feedback (user_id);
