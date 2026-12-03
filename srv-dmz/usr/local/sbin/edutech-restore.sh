#!/usr/bin/env bash
# EduTech - restauration de la base PostgreSQL depuis une sauvegarde chiffree
set -Eeuo pipefail
ARCHIVE=${1:?Usage: $0 /var/backups/edutech/srv-dmz-AAAAMMJJ-HHMMSS.tar.gz.enc}
PASSFILE=/root/.backup-pass
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
[[ $EUID -eq 0 ]] || { echo "Lancer avec sudo"; exit 1; }

echo "[1/4] Verification de l'integrite (SHA-256)"
sha256sum -c "$ARCHIVE.sha256"
echo "[2/4] Dechiffrement et extraction"
openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass "file:$PASSFILE" -in "$ARCHIVE" | tar xzf - -C "$WORK"
ls -lh "$WORK"
echo "[3/4] Restauration de la base PostgreSQL"
docker exec -i edutech-db sh -c 'psql -q -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < "$WORK/edutech-db.sql"
echo "[4/4] Verification"
docker exec edutech-db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT count(*) AS nb_cours FROM cours;"'
logger -t edutech-backup "[INFO] Restauration depuis $ARCHIVE"
echo "Restauration terminee."
