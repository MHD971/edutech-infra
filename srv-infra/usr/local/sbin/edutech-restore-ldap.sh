#!/usr/bin/env bash
# EduTech - restauration complete de l'annuaire LDAP depuis une sauvegarde chiffree
set -Eeuo pipefail
ARCHIVE=${1:?Usage: $0 /var/backups/edutech/srv-infra-AAAAMMJJ-HHMMSS.tar.gz.enc}
PASSFILE=/root/.backup-pass
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
[[ $EUID -eq 0 ]] || { echo "Lancer avec sudo"; exit 1; }

echo "[1/5] Verification de l'integrite (SHA-256)"
sha256sum -c "$ARCHIVE.sha256"
echo "[2/5] Dechiffrement"
openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass "file:$PASSFILE" -in "$ARCHIVE" | tar xzf - -C "$WORK"
echo "[3/5] Arret de slapd et mise de cote de la base actuelle"
systemctl stop slapd
mv /var/lib/ldap "/var/lib/ldap.avant-restauration-$(date +%Y%m%d-%H%M%S)"
install -d -m 700 -o openldap -g openldap /var/lib/ldap
echo "[4/5] Rechargement des donnees (slapadd)"
slapadd -n 1 -l "$WORK/ldap-data.ldif"
chown -R openldap:openldap /var/lib/ldap
systemctl start slapd
echo "[5/5] Verification"
echo "Entrees dans l'annuaire: $(ldapsearch -x -LLL -b dc=edutech,dc=local dn | grep -c '^dn:')"
logger -t edutech-backup "[INFO] Restauration LDAP depuis $ARCHIVE"
