#!/bin/bash
# ÉTAPE 1 — Nom d'hôte, fuseau horaire, heure exacte, paquets de base.
# Responsable : Pelmbia   |   Usage : sudo bash scripts/serveur/01-systeme-base.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config; exiger_debian12

info "Mise à jour des paquets"
apt-get update && DEBIAN_FRONTEND=noninteractive apt-get -y upgrade

info "Paquets de base"
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  sudo vim nano tmux curl wget git rsync gnupg ca-certificates \
  ufw systemd-timesyncd htop lsof tree unzip apache2-utils bash-completion

info "Nom d'hôte : $HOSTNAME_SRV"
hostnamectl set-hostname "$HOSTNAME_SRV"
sauvegarder_fichier /etc/hosts
if grep -q '^127.0.1.1' /etc/hosts; then
  sed -i "s/^127.0.1.1.*/127.0.1.1\t$HOSTNAME_SRV/" /etc/hosts
else
  echo -e "127.0.1.1\t$HOSTNAME_SRV" >> /etc/hosts
fi
# Les sites doivent aussi se résoudre sur le serveur lui-même (tests curl, Netdata)
grep -q "$DOMAINE_VITRINE" /etc/hosts || echo -e "127.0.0.1\t$DOMAINE_VITRINE $DOMAINE_PORTAIL" >> /etc/hosts

info "Fuseau horaire et synchronisation de l'heure"
timedatectl set-timezone "$FUSEAU"
systemctl enable --now systemd-timesyncd
timedatectl set-ntp true

journal_changement "Système de base : hostname $HOSTNAME_SRV, fuseau $FUSEAU"
ok "Étape 1 terminée"
hostnamectl | grep -E 'Static hostname|Operating System'
timedatectl | grep -E 'Time zone|synchronized'
