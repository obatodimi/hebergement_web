#!/bin/bash
# ÉTAPE 2 — IP fixe sur la 2e carte (réseau privé hôte). La carte NAT reste en DHCP.
# Responsable : Pelmbia   |   Usage : sudo bash scripts/serveur/02-reseau.sh
# À lancer DEPUIS LA CONSOLE DE LA VM (pas en SSH : le réseau redémarre).
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

ip link show "$IFACE_PRIVEE" >/dev/null 2>&1 || fail "Interface $IFACE_PRIVEE introuvable. Voir 'ip a' et corriger config.env"

F=/etc/network/interfaces
sauvegarder_fichier "$F"
if grep -q "iface $IFACE_PRIVEE" "$F"; then
  warn "$IFACE_PRIVEE est déjà configurée dans $F : rien à faire"
else
  cat >> "$F" <<EOF

# Carte 2 : réseau privé hôte (IP fixe) — ajouté le $(date +%F)
allow-hotplug $IFACE_PRIVEE
iface $IFACE_PRIVEE inet static
    address $IP_PRIVEE/$MASQUE_PRIVE
EOF
fi

ifup "$IFACE_PRIVEE" 2>/dev/null || systemctl restart networking
sleep 2
ip -br a show "$IFACE_PRIVEE"
ip -br a show "$IFACE_PRIVEE" | grep -q "$IP_PRIVEE" && ok "IP fixe $IP_PRIVEE active" || fail "IP non appliquée : vérifier $F"
journal_changement "IP fixe $IP_PRIVEE sur $IFACE_PRIVEE"

cat <<EOF

Étape suivante : installer Tailscale (VPN) sur le serveur :
  curl -fsSL https://tailscale.com/install.sh -o /tmp/tailscale.sh
  less /tmp/tailscale.sh          # relire
  sudo sh /tmp/tailscale.sh
  sudo tailscale up               # ouvrir le lien affiché
  tailscale ip -4                 # noter l'adresse 100.x.y.z et la donner au groupe
EOF
