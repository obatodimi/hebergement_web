#!/bin/bash
# ÉTAPE 18 — Politique de mises à jour (F12).
#  - Correctifs de SÉCURITÉ Debian : automatiques chaque jour (unattended-upgrades)
#  - Mise à jour complète : chaque samedi APRÈS sauvegarde (maj-hebdo.sh, lancé à la main)
#  - Pas de redémarrage automatique : décidé par l'admin (créneau annoncé)
# Responsable : Tayouo   |   Usage : sudo bash scripts/serveur/18-mises-a-jour.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

apt-get install -y unattended-upgrades apt-listchanges needrestart
install -m 644 "$KIT_DIR/configs/apt/20auto-upgrades" /etc/apt/apt.conf.d/20auto-upgrades
install -m 644 "$KIT_DIR/configs/apt/52iuc-unattended" /etc/apt/apt.conf.d/52iuc-unattended
systemctl enable --now unattended-upgrades

info "Simulation (aucune installation) :"
unattended-upgrade --dry-run -d 2>&1 | grep -E 'Allowed origins|Packages that will be upgraded|No packages found' || true
ok "Politique en place. Journal : /var/log/unattended-upgrades/unattended-upgrades.log"
echo "   Mise à jour hebdomadaire complète : sudo maj-hebdo.sh   (samedi, après la réunion)"
journal_changement "unattended-upgrades (sécurité) + maj-hebdo"
