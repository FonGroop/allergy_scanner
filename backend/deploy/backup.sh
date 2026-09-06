#!/bin/sh
set -eu
cd "$(dirname "$0")"
umask 077
mkdir -p backups
backup="backups/allergy-scanner-$(date -u +%Y%m%dT%H%M%SZ).dump"
# A failed dump must not look like a completed backup.
docker compose exec -T db pg_dump -U postgres -d allergy_scanner -Fc > "$backup.partial"
mv "$backup.partial" "$backup"
printf 'Backup saved: %s\n' "$backup"
