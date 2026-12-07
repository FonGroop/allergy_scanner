-- Scans evaluated on a phone are uploaded so every device of the account sees them.
-- "origin" records where a result was evaluated; the app never shows it.
ALTER TABLE scans ADD COLUMN origin text NOT NULL DEFAULT 'server';
-- Bumped on every write so clients can tell cheaply whether history changed.
ALTER TABLE scans ADD COLUMN updated_at timestamptz NOT NULL DEFAULT now();
