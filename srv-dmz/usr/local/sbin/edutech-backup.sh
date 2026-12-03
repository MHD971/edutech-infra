#!/usr/bin/env bash
# EduTech - sauvegarde chiffree de srv-dmz (PostgreSQL + volume Grafana + configurations)
set -Eeuo pipefail

BACKUP_DIR=/var/backups/edutech
PASSFILE=/root/.backup-pass
RETENTION_DAYS=7
LOG=/var/log/edutech-backup.log
STAMP=$(date +%Y%m%d-%H%M%S)
WORK=$(mktemp -d)

log()     { echo "$(date '+%F %T') [$1] $2" | tee -a "$LOG"; logger -t edutech-backup "[$1] $2"; }
cleanup() { rm -rf "$WORK"; }
fail()    { log ERREUR "Echec a la ligne $1 (code $2)"; cleanup; exit 1; }
trap 'fail $LINENO $?' ERR
trap cleanup EXIT

[[ $EUID -eq 0 ]] || { echo "Lancer avec sudo"; exit 1; }
[[ -r $PASSFILE ]] || { log ERREUR "Phrase secrete absente: $PASSFILE"; exit 1; }
mkdir -p "$BACKUP_DIR" && chmod 700 "$BACKUP_DIR"
log INFO "Debut de la sauvegarde $STAMP"

docker exec edutech-db sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" --clean --if-exists' > "$WORK/edutech-db.sql"
log INFO "Dump PostgreSQL: $(du -h "$WORK/edutech-db.sql" | cut -f1)"

docker run --rm -v monitoring_grafana-data:/data:ro -v "$WORK":/out alpine tar czf /out/grafana-data.tgz -C /data .
log INFO "Volume Grafana archive"

tar czf "$WORK/configs.tgz" /opt/edutech /opt/monitoring /etc/nftables.conf /etc/docker/daemon.json 2>/dev/null
log INFO "Configurations archivees"

ARCHIVE="$BACKUP_DIR/srv-dmz-$STAMP.tar.gz.enc"
tar czf - -C "$WORK" . | openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -salt -pass "file:$PASSFILE" -out "$ARCHIVE"
chmod 600 "$ARCHIVE"
sha256sum "$ARCHIVE" > "$ARCHIVE.sha256"
log INFO "Archive chiffree: $ARCHIVE ($(du -h "$ARCHIVE" | cut -f1))"

find "$BACKUP_DIR" -name 'srv-dmz-*' -mtime +$RETENTION_DAYS -delete
log INFO "Fin - $(ls "$BACKUP_DIR"/srv-dmz-*.enc | wc -l) sauvegarde(s) conservee(s)"
