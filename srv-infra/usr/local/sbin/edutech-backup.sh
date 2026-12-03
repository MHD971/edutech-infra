#!/usr/bin/env bash
# EduTech - sauvegarde chiffree de srv-infra (annuaire LDAP + DNS/DHCP + Samba + CUPS)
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

# 1. Annuaire LDAP: configuration (n0) et donnees (n1), sans arreter slapd
slapcat -n 0 > "$WORK/ldap-config.ldif"
slapcat -n 1 > "$WORK/ldap-data.ldif"
log INFO "Annuaire LDAP exporte: $(grep -c '^dn:' "$WORK/ldap-data.ldif") entrees"

# 2. Configurations + fichiers partages Samba
tar czf "$WORK/configs.tgz" /etc/ldap /etc/bind /etc/dhcp /etc/samba /etc/cups /etc/sssd /etc/nftables.conf /var/lib/samba/private 2>/dev/null
tar czf "$WORK/partages.tgz" /srv/samba 2>/dev/null
log INFO "Configurations et partages Samba archives"

# 3. Archive unique chiffree AES-256 + empreinte SHA-256
ARCHIVE="$BACKUP_DIR/srv-infra-$STAMP.tar.gz.enc"
tar czf - -C "$WORK" . | openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -salt -pass "file:$PASSFILE" -out "$ARCHIVE"
chmod 600 "$ARCHIVE"
sha256sum "$ARCHIVE" > "$ARCHIVE.sha256"
log INFO "Archive chiffree: $ARCHIVE ($(du -h "$ARCHIVE" | cut -f1))"

# 4. Retention 7 jours
find "$BACKUP_DIR" -name 'srv-infra-*' -mtime +$RETENTION_DAYS -delete
log INFO "Fin - $(ls "$BACKUP_DIR"/srv-infra-*.enc | wc -l) sauvegarde(s) conservee(s)"
