#!/bin/bash
# ÉTAPE 5 — Pare-feu UFW : seuls 22, 80, 443 ouverts.
# Responsable : Pelmbia   |   Usage : sudo bash scripts/serveur/05-pare-feu.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

apt-get install -y ufw
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp comment 'SSH et SFTP'     # EN PREMIER, sinon on se coupe
ufw allow 80/tcp comment 'HTTP (redirige vers HTTPS)'
ufw allow 443/tcp comment 'HTTPS'
ufw logging low
ufw --force enable
ufw status verbose

info "Services en écoute (tout ce qui n'est pas sur 127.0.0.1 est joignable) :"
ss -tlnp
warn "Rappel : le trafic qui arrive par Tailscale (interface tailscale0) peut contourner UFW."
warn "Les outils internes (MariaDB 3306, Netdata 19999) doivent écouter sur 127.0.0.1 uniquement."
journal_changement "UFW activé : 22, 80, 443"
