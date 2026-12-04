#!/bin/bash
# Configure le poste d'un membre (Linux / macOS) : fichier hosts + raccourci SSH "srv".
# Usage : bash configurer-poste.sh <IP_tailscale_du_serveur> <mon_login_serveur>
#   ex  : bash configurer-poste.sh 100.64.12.34 tayouo
# Le jour de la soutenance (VM sur le PC présenté) : utiliser 192.168.56.10 à la place.
set -euo pipefail
IP="${1:?IP du serveur (100.x.y.z)}"; LOGIN="${2:?ton login sur le serveur}"
DOMS="vitrine.local portail.local"

# 1) /etc/hosts : on remplace l'ancienne ligne du projet s'il y en a une
sudo cp /etc/hosts /etc/hosts.bak
sudo sed -i.tmp '/# projet-hebergement-groupe3$/d' /etc/hosts && sudo rm -f /etc/hosts.tmp
echo "$IP $DOMS # projet-hebergement-groupe3" | sudo tee -a /etc/hosts >/dev/null
echo "hosts : $(grep groupe3 /etc/hosts)"

# 2) ~/.ssh/config : raccourci "ssh srv"
mkdir -p ~/.ssh && chmod 700 ~/.ssh
touch ~/.ssh/config && chmod 600 ~/.ssh/config
if ! grep -q '^Host srv$' ~/.ssh/config; then
  cat >> ~/.ssh/config <<EOF

Host srv
    HostName $IP
    User $LOGIN
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60
    # tunnel automatique vers Netdata : http://localhost:19999 quand "ssh srv" est ouvert
    LocalForward 19999 localhost:19999
EOF
else
  echo "Une entrée 'Host srv' existe déjà dans ~/.ssh/config : vérifier HostName = $IP"
fi
ping -c1 -W3 "$IP" >/dev/null 2>&1 && echo "Serveur joignable ✅  ->  ssh srv" || echo "Serveur injoignable : tailscale status ? PC hôte allumé ?"
