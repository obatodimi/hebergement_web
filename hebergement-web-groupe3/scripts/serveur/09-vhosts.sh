#!/bin/bash
# ÉTAPE 9 — Hôtes virtuels HTTPS pour les deux sites.
# Responsable : Selle   |   Usage : sudo bash scripts/serveur/09-vhosts.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config
[ -f /etc/ssl/certs/iuc.pem ] || fail "Certificat absent : lancer d'abord l'étape 8"

for s in vitrine portail; do
  dst="/etc/apache2/sites-available/$s.conf"
  sauvegarder_fichier "$dst"
  sed -e "s/__DOMAINE_VITRINE__/$DOMAINE_VITRINE/g" -e "s/__DOMAINE_PORTAIL__/$DOMAINE_PORTAIL/g" \
      "$KIT_DIR/configs/apache/$s.conf" > "$dst"
done

# Page d'attente tant que les sites ne sont pas déployés
[ -e /var/www/vitrine/public/index.php ] || [ -e /var/www/vitrine/public/index.html ] || \
  echo "<h1>$DOMAINE_VITRINE : en construction</h1>" > /var/www/vitrine/public/index.html

a2enmod ssl rewrite headers >/dev/null
a2ensite vitrine portail >/dev/null
a2dissite 000-default default-ssl >/dev/null 2>&1 || true
apache2ctl configtest || fail "Erreur de configuration Apache (rien n'a été rechargé)"
systemctl reload apache2

ok "Hôtes virtuels actifs (preuve F3) :"
apache2ctl -S 2>&1 | grep -E 'namevhost|port'
curl -sI "http://$DOMAINE_VITRINE/" | head -3
journal_changement "VirtualHosts $DOMAINE_VITRINE et $DOMAINE_PORTAIL"
