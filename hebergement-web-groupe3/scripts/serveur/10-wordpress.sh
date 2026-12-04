#!/bin/bash
# ÉTAPE 10 — Site vitrine WordPress (installation automatique avec WP-CLI).
# Responsable : Selle   |   Usage : sudo bash scripts/serveur/10-wordpress.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

WEB=/var/www/vitrine/public
PW_DB="$(secret db_vitrine)"
PW_ADMIN="$(secret wp_admin)"

# WP-CLI : outil officiel en ligne de commande (installe, met à jour, sauvegarde WordPress)
if ! command -v wp >/dev/null; then
  curl -fsSL -o /usr/local/bin/wp https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
  chmod 755 /usr/local/bin/wp
fi
WP="sudo -u www-data env WP_CLI_CACHE_DIR=/tmp/wp-cli-cache wp --path=$WEB"

rm -f "$WEB/index.html"
chown -R www-data:www-data /var/www/vitrine/public

if [ ! -f "$WEB/wp-load.php" ]; then
  $WP core download --locale=fr_FR
fi

if [ ! -f "$WEB/wp-config.php" ]; then
  $WP config create --dbname="$DB_VITRINE" --dbuser="$DB_VITRINE_USER" --dbpass="$PW_DB" \
      --dbhost=localhost --dbcharset=utf8mb4 --locale=fr_FR
  $WP config set DISALLOW_FILE_EDIT true --raw     # pas d'éditeur de code dans l'admin
  $WP config set WP_AUTO_UPDATE_CORE minor
  $WP config set FORCE_SSL_ADMIN true --raw
fi

# L'installation se fait ICI (pas d'assistant web laissé ouvert = piège n°1 du CDC)
if ! $WP core is-installed 2>/dev/null; then
  $WP core install --url="https://$DOMAINE_VITRINE" --title="$WP_TITRE" \
      --admin_user="$WP_ADMIN_USER" --admin_password="$PW_ADMIN" \
      --admin_email="$WP_ADMIN_EMAIL" --skip-email
  $WP rewrite structure '/%postname%/'
  $WP option update blogdescription "Former, innover, réussir"
  $WP option update timezone_string "$FUSEAU"

  # Pages demandées par le cahier des charges (contenu fictif)
  ID_ACC=$($WP post create --post_type=page --post_status=publish --post_title="Accueil" --porcelain \
      --post_content="<h2>Bienvenue</h2><p>Notre établissement accueille 1 500 étudiants et 60 enseignants.</p><p>Consultez nos formations et accédez au <a href=\"https://$DOMAINE_PORTAIL\">portail étudiant</a>.</p>")
  $WP post create --post_type=page --post_status=publish --post_title="Formations" \
      --post_content="<h2>Nos formations</h2><ul><li>Licence Informatique</li><li>Licence Réseaux et Télécoms</li><li>BTS Génie logiciel</li><li>Master Systèmes d'information</li></ul>"
  ID_ACT=$($WP post create --post_type=page --post_status=publish --post_title="Actualités" --porcelain)
  $WP post create --post_type=page --post_status=publish --post_title="Contact" \
      --post_content="<h2>Nous contacter</h2><p>Adresse : (fictive) BP 0000, Douala<br>Téléphone : (fictif) 6 00 00 00 00<br>Courriel : contact@$DOMAINE_VITRINE</p>"
  $WP option update show_on_front page
  $WP option update page_on_front "$ID_ACC"
  $WP option update page_for_posts "$ID_ACT"
  $WP post create --post_status=publish --post_title="Publication des résultats du semestre" \
      --post_content="Les résultats sont consultables sur le portail étudiant."
  $WP post create --post_status=publish --post_title="Ouverture des inscriptions" \
      --post_content="Les inscriptions sont ouvertes en ligne."
  $WP plugin delete hello akismet 2>/dev/null || true
fi

# Droits : www-data propriétaire, rien d'exécutable en écriture pour "autres"
find "$WEB" -type d -exec chmod 755 {} \;
find "$WEB" -type f -exec chmod 644 {} \;
chmod 600 "$WEB/wp-config.php"   # lisible par www-data seul (le compte SFTP ne le lit pas)

ok "WordPress installé : https://$DOMAINE_VITRINE  (admin : https://$DOMAINE_VITRINE/wp-admin)"
echo "   Identifiant : $WP_ADMIN_USER   Mot de passe : sudo cat $SECRETS_DIR/wp_admin"
$WP core version
journal_changement "WordPress installé sur $DOMAINE_VITRINE"
