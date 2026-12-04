#!/bin/bash
# ÉTAPE 6 — Pile LAMP : Apache + MariaDB + PHP 8.2 et dossiers des sites.
# Responsable : Selle   |   Usage : sudo bash scripts/serveur/06-pile-web.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

DEBIAN_FRONTEND=noninteractive apt-get install -y \
  apache2 mariadb-server mariadb-client \
  php libapache2-mod-php php-mysql php-mbstring php-xml php-curl php-zip \
  php-gd php-intl php-opcache php-imagick

systemctl enable --now apache2 mariadb

# Sécurisation MariaDB (équivalent non interactif de mariadb-secure-installation)
mariadb <<'SQL'
DELETE FROM mysql.global_priv WHERE User='';
DELETE FROM mysql.global_priv WHERE User='root' AND Host NOT IN ('localhost','127.0.0.1','::1');
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';
FLUSH PRIVILEGES;
SQL
ok "MariaDB sécurisé (root se connecte uniquement en local via 'sudo mariadb')"

# MariaDB n'écoute que localement
install -m 644 "$KIT_DIR/configs/mariadb/60-iuc.cnf" /etc/mysql/mariadb.conf.d/60-iuc.cnf
systemctl restart mariadb

# Dossiers des sites (public = seule partie servie par Apache)
mkdir -p /var/www/vitrine/public /var/www/portail/{public,app,stockage} /var/log/portail
chown -R www-data:www-data /var/www/portail/stockage /var/log/portail
chmod 750 /var/www/portail/stockage

echo "ServerName $HOSTNAME_SRV" > /etc/apache2/conf-available/servername.conf
a2enconf servername >/dev/null
a2enmod ssl rewrite headers deflate expires >/dev/null
a2dissite 000-default >/dev/null 2>&1 || true
systemctl reload apache2

journal_changement "Pile LAMP installée"
ok "Versions installées (à noter dans le dossier technique) :"
apache2 -v | head -1; mariadb --version; php -v | head -1
ss -tlnp | grep -E ':(80|3306)\b' || true
