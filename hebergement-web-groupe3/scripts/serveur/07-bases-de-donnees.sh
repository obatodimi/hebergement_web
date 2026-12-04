#!/bin/bash
# ÉTAPE 7 — Une base et un utilisateur dédié par application (moindre privilège).
# Responsable : Selle   |   Usage : sudo bash scripts/serveur/07-bases-de-donnees.sh
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

PW_V="$(secret db_vitrine)"
PW_P="$(secret db_portail)"

mariadb <<SQL
CREATE DATABASE IF NOT EXISTS \`$DB_VITRINE\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '$DB_VITRINE_USER'@'localhost' IDENTIFIED BY '$PW_V';
ALTER USER '$DB_VITRINE_USER'@'localhost' IDENTIFIED BY '$PW_V';
GRANT ALL PRIVILEGES ON \`$DB_VITRINE\`.* TO '$DB_VITRINE_USER'@'localhost';

CREATE DATABASE IF NOT EXISTS \`$DB_PORTAIL\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '$DB_PORTAIL_USER'@'localhost' IDENTIFIED BY '$PW_P';
ALTER USER '$DB_PORTAIL_USER'@'localhost' IDENTIFIED BY '$PW_P';
-- Le portail ne peut QUE lire/écrire des lignes : pas de DROP, ALTER, CREATE
GRANT SELECT, INSERT, UPDATE, DELETE ON \`$DB_PORTAIL\`.* TO '$DB_PORTAIL_USER'@'localhost';
FLUSH PRIVILEGES;
SQL

info "Création des tables du portail"
mariadb "$DB_PORTAIL" < "$KIT_DIR/sites/portail/sql/schema.sql"

ok "Bases créées. Preuve F4 :"
mariadb -e "SHOW GRANTS FOR '$DB_VITRINE_USER'@'localhost'; SHOW GRANTS FOR '$DB_PORTAIL_USER'@'localhost';"
warn "Mots de passe générés dans $SECRETS_DIR/ (root seulement). Les copier dans le gestionnaire :"
echo "   sudo cat $SECRETS_DIR/db_vitrine ; sudo cat $SECRETS_DIR/db_portail"
journal_changement "Bases $DB_VITRINE et $DB_PORTAIL + utilisateurs dédiés"
