#!/bin/bash
# ÉTAPE 14 — En-têtes de sécurité, compression, cache, réglages PHP/OPcache.
# Responsable : Tchinda (+ Selle)   |   Usage : sudo bash scripts/serveur/14-durcissement-performance.sh [--sans-opcache]
# IMPORTANT : faire les mesures "AVANT" (tests/test-charge.sh) AVANT de lancer ce script.
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

PHPV=$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')
install -m 644 "$KIT_DIR/configs/apache/zz-durcissement.conf" /etc/apache2/conf-available/zz-durcissement.conf
install -m 644 "$KIT_DIR/configs/php/99-iuc.ini" "/etc/php/$PHPV/apache2/conf.d/99-iuc.ini"
if [ "${1:-}" = "--sans-opcache" ]; then
  sed -i 's/^opcache.enable = 1/opcache.enable = 0/' "/etc/php/$PHPV/apache2/conf.d/99-iuc.ini"
  warn "OPcache désactivé (pour mesurer son effet séparément)"
fi

a2enmod headers deflate expires >/dev/null
a2enconf zz-durcissement >/dev/null
apache2ctl configtest || fail "Erreur de configuration : rien n'a été redémarré"
systemctl restart apache2

ok "En-têtes visibles (preuve) :"
curl -sI "https://$DOMAINE_VITRINE/" | grep -Ei 'server:|strict-transport|x-frame|x-content|referrer|permissions' || true
php -i 2>/dev/null | grep -E '^opcache.enable ' || true
journal_changement "Durcissement Apache + PHP/OPcache"

cat <<EOF

Optimisation WordPress supplémentaire (cache de pages) — à mesurer séparément :
  sudo -u www-data wp --path=/var/www/vitrine/public plugin install wp-super-cache --activate
  sudo -u www-data wp --path=/var/www/vitrine/public super-cache enable   # si la commande existe
  (sinon : Réglages > WP Super Cache > Activer, dans l'admin)
EOF
