#!/bin/bash
# ÉTAPE 13 — Fail2ban : SSH, portail, WordPress, récidivistes.
# Responsable : Tchinda   |   Usage : sudo bash scripts/serveur/13-fail2ban.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

apt-get install -y fail2ban python3-systemd nftables
mkdir -p /var/log/portail && touch /var/log/portail/auth.log /var/log/apache2/vitrine_access.log
sed "s/__IP_PRIVEE__/$IP_PRIVEE/" "$KIT_DIR/configs/fail2ban/jail.local" > /etc/fail2ban/jail.local
install -m 644 "$KIT_DIR"/configs/fail2ban/filter.d/*.conf /etc/fail2ban/filter.d/

fail2ban-client -t || fail "Configuration Fail2ban invalide"
systemctl enable fail2ban
systemctl restart fail2ban
sleep 2
fail2ban-client status
nft list table inet f2b-table >/dev/null 2>&1 && ok "Table nftables f2b-table présente" || warn "Table f2b-table pas encore créée (normal tant qu'aucune IP n'est bannie)"
ok "Fail2ban actif. Commandes utiles :"
cat <<'EOF'
   sudo fail2ban-client status sshd                 # IP bannies
   sudo fail2ban-client set sshd unbanip ADRESSE    # débannir
   sudo fail2ban-client banned                      # toutes les prisons
   sudo fail2ban-regex /var/log/portail/auth.log portail-auth   # tester un filtre
EOF
journal_changement "Fail2ban : sshd, portail-auth, wordpress-login, recidive"
