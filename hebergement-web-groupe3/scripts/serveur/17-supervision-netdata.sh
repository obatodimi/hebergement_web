#!/bin/bash
# ÉTAPE 17 — Supervision Netdata (CPU, RAM, disque, trafic, disponibilité des sites).
# Responsable : Tayouo   |   Usage : sudo bash scripts/serveur/17-supervision-netdata.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

if ! command -v netdata >/dev/null && [ ! -x /usr/sbin/netdata ]; then
  wget -qO /tmp/netdata-kickstart.sh https://get.netdata.cloud/kickstart.sh
  info "Script téléchargé dans /tmp/netdata-kickstart.sh (le relire avec less avant, comme demandé dans le CDC)"
  sh /tmp/netdata-kickstart.sh --non-interactive --stable-channel --disable-telemetry
fi
CFG=/etc/netdata
[ -d "$CFG" ] || CFG=/opt/netdata/etc/netdata

# 1) Tableau de bord accessible UNIQUEMENT en local (on y accède par tunnel SSH)
if ! grep -q '^\s*bind to\s*=\s*127.0.0.1' "$CFG/netdata.conf" 2>/dev/null; then
  printf '\n[web]\n    bind to = 127.0.0.1\n' >> "$CFG/netdata.conf"
fi

# 2) Vérification de disponibilité des deux sites
mkdir -p "$CFG/go.d"
cat > "$CFG/go.d/httpcheck.conf" <<EOF
jobs:
  - name: vitrine
    url: https://$DOMAINE_VITRINE/
    timeout: 5
    status_accepted: [200, 301, 302]
  - name: portail
    url: https://$DOMAINE_PORTAIL/
    timeout: 5
    status_accepted: [200]
EOF

# 3) Notifications Telegram (si configuré dans config.env)
if [ -n "$TELEGRAM_TOKEN" ]; then
  cat > "$CFG/health_alarm_notify.conf" <<EOF
SEND_TELEGRAM="YES"
TELEGRAM_BOT_TOKEN="$TELEGRAM_TOKEN"
DEFAULT_RECIPIENT_TELEGRAM="$TELEGRAM_CHAT_ID"
EOF
  chown root:netdata "$CFG/health_alarm_notify.conf" 2>/dev/null || true
  chmod 640 "$CFG/health_alarm_notify.conf"
fi

systemctl restart netdata
sleep 5
ss -tlnp | grep 19999 || true
ss -tlnp | grep 19999 | grep -q '127.0.0.1' && ok "Netdata écoute seulement en local (19999 non exposé)" \
  || warn "Vérifier que 19999 n'est PAS sur 0.0.0.0"

ok "Netdata installé. Depuis ton PC :"
cat <<EOF
   ssh -L 19999:localhost:19999 srv        # laisser ouvert
   puis ouvrir http://localhost:19999      # tableau de bord
 Tester une notification :
   sudo -u netdata $( [ -x /usr/libexec/netdata/plugins.d/alarm-notify.sh ] && echo /usr/libexec/netdata/plugins.d/alarm-notify.sh || echo /opt/netdata/usr/libexec/netdata/plugins.d/alarm-notify.sh ) test
EOF
journal_changement "Netdata (127.0.0.1:19999) + httpcheck des 2 sites"
