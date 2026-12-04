#!/bin/bash
# ÉTAPE 11 — Déploiement du portail étudiant (PHP) + données FICTIVES.
# Responsable : Selle   |   Usage : sudo bash scripts/serveur/11-portail.sh
# Peut être relancé pour redéployer une nouvelle version du code (les données restent).
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

SRC="$KIT_DIR/sites/portail"
DST=/var/www/portail
PW_P="$(secret db_portail)"

mkdir -p "$DST"/{public,app,stockage} /var/log/portail
rsync -a --delete --exclude 'config.local.php' "$SRC/public/" "$DST/public/"
rsync -a --exclude 'config.local.php' "$SRC/app/" "$DST/app/"

# Fichier de configuration avec le secret (jamais dans Git)
cat > "$DST/app/config.local.php" <<EOF
<?php
return [
    'db_dsn'  => 'mysql:host=localhost;dbname=$DB_PORTAIL;charset=utf8mb4',
    'db_user' => '$DB_PORTAIL_USER',
    'db_pass' => '$PW_P',
    'stockage' => '$DST/stockage',
    'journal_auth' => '/var/log/portail/auth.log',
];
EOF

# Droits : le code appartient à root (www-data ne peut pas le modifier), lecture pour www-data
chown -R root:www-data "$DST/public" "$DST/app"
find "$DST/public" "$DST/app" -type d -exec chmod 750 {} \;
find "$DST/public" "$DST/app" -type f -exec chmod 640 {} \;
chown -R www-data:www-data "$DST/stockage" /var/log/portail
chmod 750 "$DST/stockage" /var/log/portail
touch /var/log/portail/auth.log && chown www-data:www-data /var/log/portail/auth.log

# Données fictives (une seule fois)
NB=$(mariadb -N "$DB_PORTAIL" -e "SELECT COUNT(*) FROM etudiants" 2>/dev/null || echo 0)
if [ "$NB" = "0" ]; then
  info "Insertion des étudiants et notes fictifs"
  php "$SRC/sql/donnees-fictives.php" | mariadb "$DB_PORTAIL"
fi

systemctl reload apache2
ok "Portail déployé : https://$DOMAINE_PORTAIL"
echo "   Comptes de test : matricules IUC24001 à IUC24030, mot de passe : Etudiant2026!"
echo "   (données fictives — changer ce mot de passe commun si le portail est exposé)"
journal_changement "Portail déployé"
