# EduTech Campus — Infrastructure Linux & DevSecOps

Projet A26 · Administration des réseaux (420-3R4-VL) · Cégep de Valleyfield
Réalisé individuellement par Mehdi.

Infrastructure d'hébergement sécurisée, segmentée, conteneurisée et supervisée pour la
plateforme d'apprentissage d'EduTech Campus, déployée sur 4 machines virtuelles
**Ubuntu Server 26.04 LTS** (VirtualBox).

![Architecture](docs/architecture.png)

## Architecture

| Machine   | Rôle                                   | Gestion       | DMZ          | LAN           |
|-----------|----------------------------------------|---------------|--------------|---------------|
| gw        | Passerelle, NAT, pare-feu, bastion SSH | 192.168.56.10 | 172.16.10.1  | 172.16.20.1   |
| srv-dmz   | Docker : Nginx, portail, API, PostgreSQL, Prometheus, Grafana | 192.168.56.11 | 172.16.10.10 | — |
| srv-infra | BIND9, DHCP, OpenLDAP (TLS), Samba, CUPS | 192.168.56.12 | —           | 172.16.20.10  |
| client    | Poste de travail (DHCP réservé, SSSD/PAM) | —            | —            | 172.16.20.100 |

## Les 5 piliers

| Pilier | Contenu | Fichiers principaux |
|--------|---------|---------------------|
| 1. Réseau et sécurité | Zones DMZ / LAN / gestion, routage et NAT, nftables (refus par défaut), SSH par clé Ed25519, bastion, Fail2Ban, DNS BIND9, DHCP avec réservation | `gw/etc/nftables.conf`, `*/etc/netplan/60-lab.yaml`, `*/etc/ssh/sshd_config.d/10-hardening.conf`, `gw/etc/fail2ban/jail.local`, `srv-infra/etc/bind/`, `srv-infra/etc/dhcp/dhcpd.conf` |
| 2. Identités et partages | Annuaire OpenLDAP (StartTLS/LDAPS, CA interne), SSSD/PAM, Samba cloisonné par groupes LDAP, CUPS (IPP 631) | `srv-infra/home/mehdi/edutech-ldap.ldif`, `srv-infra/etc/samba/smb.conf`, `srv-infra/etc/cups/cupsd.conf`, `*/etc/sssd/sssd.conf` |
| 3. Conteneurs et reverse proxy | Docker Compose multi-tiers (portail, API, PostgreSQL), réseaux bridge isolés, Nginx HTTPS + HTTP/2, en-têtes de sécurité, limitation de débit | `srv-dmz/opt/edutech/` |
| 4. Automatisation et sauvegarde | Scripts Bash robustes, sauvegardes chiffrées AES-256 (base, volumes, LDAP), cron, logrotate, restauration testée | `srv-dmz/usr/local/sbin/`, `srv-infra/usr/local/sbin/`, `*/etc/cron.d/`, `*/etc/logrotate.d/` |
| 5. Supervision | node_exporter, métriques Docker, Prometheus, 4 alertes critiques, Grafana derrière Nginx | `srv-dmz/opt/monitoring/` |

## Organisation du dépôt

Chaque dossier reproduit l'arborescence réelle du serveur concerné :

```
gw/         passerelle (réseau, pare-feu, SSH, Fail2Ban)
srv-infra/  DNS, DHCP, LDAP, Samba, CUPS, sauvegarde LDAP
srv-dmz/    pile Docker, supervision, sauvegarde de la base
client/     réseau et intégration LDAP du poste client
docs/       schéma d'architecture, configuration SSH de l'administrateur
```

## Déploiement (résumé)

1. Cloner le gabarit Ubuntu, réinitialiser `/etc/machine-id`, nommer chaque machine.
2. Copier les fichiers du dossier du serveur vers `/` en respectant les chemins.
3. Valider avant d'appliquer : `netplan apply`, `nft -c -f /etc/nftables.conf`, `sshd -t`,
   `named-checkconf`, `dhcpd -t`, `testparm`, `nginx -t`.
4. srv-dmz : créer `.env` à partir de `.env.example`, puis `docker compose up -d --build`
   dans `/opt/edutech` et `/opt/monitoring`.
5. Générer `/root/.backup-pass` et lancer une première sauvegarde :
   `sudo /usr/local/sbin/edutech-backup.sh`.

La procédure détaillée, la matrice des flux, le plan de sauvegarde et la procédure de
restauration sont dans le *Guide d'exploitation & Cahier technique* remis avec le projet.

## Restauration après incident

```bash
# Base PostgreSQL (srv-dmz)
sudo /usr/local/sbin/edutech-restore.sh /var/backups/edutech/srv-dmz-AAAAMMJJ-HHMMSS.tar.gz.enc
# Annuaire LDAP (srv-infra)
sudo /usr/local/sbin/edutech-restore-ldap.sh /var/backups/edutech/srv-infra-AAAAMMJJ-HHMMSS.tar.gz.enc
```

## Sécurité du dépôt

Aucun secret n'est versionné : clés privées, fichiers `.env` et phrases secrètes de
sauvegarde sont exclus (`.gitignore`). Seul le certificat **public** de la CA interne
(`srv-infra/etc/ldap/tls/ca.crt`) et le certificat web public sont présents.

## Flux de travail Git

Une branche de fonctionnalité par grand chantier, fusionnée par Pull Request :
`feature/docker-nginx` (#1), `feature/monitoring` (#2), `feature/backups` (#3).
