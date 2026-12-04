#!/bin/bash
# Fonctions communes à tous les scripts. Ne pas exécuter directement.
# Utilisation dans un script :  source "$(dirname "$0")/../lib.sh"

set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SECRETS_DIR="/root/secrets-iuc"

VERT='\033[0;32m'; ROUGE='\033[0;31m'; JAUNE='\033[1;33m'; BLEU='\033[0;34m'; FIN='\033[0m'
ok()    { echo -e "${VERT}[OK]${FIN} $*"; }
info()  { echo -e "${BLEU}[..]${FIN} $*"; }
warn()  { echo -e "${JAUNE}[!!]${FIN} $*"; }
fail()  { echo -e "${ROUGE}[ERREUR]${FIN} $*" >&2; exit 1; }

charger_config() {
  [ -f "$KIT_DIR/config.env" ] || fail "config.env absent. Faire : cp config.env.exemple config.env puis l'adapter."
  # shellcheck disable=SC1091
  source "$KIT_DIR/config.env"
}

exiger_root() {
  [ "$(id -u)" -eq 0 ] || fail "Lancer ce script avec sudo : sudo bash $0"
}

exiger_debian12() {
  grep -q 'VERSION_ID="12"' /etc/os-release || warn "Ce n'est pas Debian 12 : les commandes peuvent différer."
}

# Copie de sécurité d'un fichier avant modification (fichier.bak.DATE)
sauvegarder_fichier() {
  local f="$1"
  [ -f "$f" ] && cp -a "$f" "$f.bak.$(date +%F_%H%M%S)" && info "Copie de sécurité : $f.bak.*"
  return 0
}

# Génère (une seule fois) un mot de passe et le range dans /root/secrets-iuc/<nom>
secret() {
  local nom="$1"
  install -d -m 700 "$SECRETS_DIR"
  if [ ! -s "$SECRETS_DIR/$nom" ]; then
    (umask 077; openssl rand -base64 24 | tr -d '/+=' | cut -c1-24 > "$SECRETS_DIR/$nom")
  fi
  cat "$SECRETS_DIR/$nom"
}

# Ligne pour le CHANGELOG (à recopier dans CHANGELOG.md du dépôt)
journal_changement() {
  echo "| $(date +%F) | ${SUDO_USER:-root} | $* | | |" >> /var/log/iuc-changements.log
}
