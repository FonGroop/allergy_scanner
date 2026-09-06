#!/bin/sh
set -eu
# The API owns its schema, but is not a PostgreSQL superuser.
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'SQL'
\getenv app_password POSTGRES_APP_PASSWORD
CREATE ROLE allergy_app LOGIN PASSWORD :'app_password';
CREATE SCHEMA allergy AUTHORIZATION allergy_app;
ALTER ROLE allergy_app IN DATABASE allergy_scanner SET search_path TO allergy;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT CONNECT ON DATABASE allergy_scanner TO allergy_app;
SQL
