#!/bin/bash
# ÉTAPE 0 — Vérifie que la VM est prête avant de commencer (ne modifie rien).
# Usage : sudo bash scripts/serveur/00-verifier-prerequis.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

info "Système :"; grep PRETTY_NAME /etc/os-release
exiger_debian12
info "Architecture : $(uname -m)"
info "Mémoire :"; free -h | head -2
info "Disques :"; lsblk -o NAME,SIZE,TYPE,MOUNTPOINT
info "Interfaces réseau :"; ip -br a

ping -c1 -W3 deb.debian.org >/dev/null 2>&1 && ok "Internet OK" || warn "Pas d'accès Internet (vérifier la carte NAT)"
ip link show "$IFACE_PRIVEE" >/dev/null 2>&1 && ok "Interface $IFACE_PRIVEE présente" \
  || warn "Interface $IFACE_PRIVEE absente : corriger IFACE_PRIVEE dans config.env"
lsblk -dn -o NAME "$DISQUE_BACKUP" >/dev/null 2>&1 && ok "Disque de sauvegarde $DISQUE_BACKUP présent" \
  || warn "Disque $DISQUE_BACKUP absent : ajouter un 2e disque virtuel de 15 Go (VM éteinte)"

for m in $MEMBRES; do
  [ -s "$KIT_DIR/cles-publiques/$m.pub" ] && ok "Clé de $m présente" || warn "Clé manquante : cles-publiques/$m.pub"
done
command -v sudo >/dev/null && ok "sudo installé" || warn "sudo absent : su - puis apt install sudo"
timedatectl | grep -E 'Time zone|synchronized'
