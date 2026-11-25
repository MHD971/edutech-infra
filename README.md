# EduTech Campus - Infrastructure Linux & DevSecOps

Projet A26 - Administration des reseaux (420-3R4-VL)

## Architecture
| Machine   | Role                                   | MGMT          | DMZ          | LAN          |
|-----------|----------------------------------------|---------------|--------------|--------------|
| gw        | Passerelle, NAT, pare-feu, bastion SSH | 192.168.56.10 | 172.16.10.1  | 172.16.20.1  |
| srv-dmz   | Docker, Nginx, supervision             | 192.168.56.11 | 172.16.10.10 | -            |
| srv-infra | DNS, DHCP, LDAP, Samba, CUPS           | 192.168.56.12 | -            | 172.16.20.10 |
| client    | Poste client (DHCP, LDAP)              | -             | -            | 172.16.20.100|

## Organisation du depot
Chaque dossier reproduit l'arborescence reelle du serveur (ex: `gw/etc/nftables.conf`).
