#!/bin/bash
# ÉTAPE 15 — Préparer le 2e disque et le monter sur /backup.
# Responsable : Tayouo (vérifié par Pelmbia)  |  Usage : sudo bash scripts/serveur/15-disque-sauvegarde.sh
# ATTENTION : le formatage EFFACE le disque. Prendre un snapshot de la VM avant.
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config
D="$DISQUE_BACKUP"

if mountpoint -q /backup; then ok "/backup est déjà monté :"; df -h /backup; exit 0; fi
[ -b "$D" ] || fail "$D n'existe pas. Voir lsblk"

lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT
# Garde-fous : refuser le disque système ou un disque déjà utilisé
RACINE=$(lsblk -no PKNAME "$(findmnt -no SOURCE /)")
[ "/dev/$RACINE" != "$D" ] || fail "$D est le disque SYSTÈME. Abandon."
[ -z "$(lsblk -no MOUNTPOINT "$D" | tr -d '[:space:]')" ] || fail "$D (ou une partition) est monté. Abandon."
FS=$(blkid -o value -s TYPE "$D" 2>/dev/null || true)

if [ -n "$FS" ]; then
  warn "$D contient déjà un système de fichiers ($FS) : il ne sera PAS formaté."
else
  echo; warn "Le disque $D ($(lsblk -dno SIZE "$D")) va être FORMATÉ. Toutes ses données seront perdues."
  read -r -p "Tape exactement OUI-FORMATER pour continuer : " REP
  [ "$REP" = "OUI-FORMATER" ] || fail "Annulé."
  mkfs.ext4 -L sauvegardes "$D"
fi

mkdir -p /backup
UUID=$(blkid -o value -s UUID "$D")
sauvegarder_fichier /etc/fstab
grep -q "$UUID" /etc/fstab || echo "UUID=$UUID  /backup  ext4  defaults,nofail,noexec,nosuid,nodev  0  2" >> /etc/fstab
systemctl daemon-reload
mount -a
mountpoint -q /backup || fail "Montage impossible : vérifier /etc/fstab"
chmod 700 /backup
ok "Disque monté (redémarrage compris) :"; df -h /backup
journal_changement "Disque $D monté sur /backup (UUID $UUID)"
