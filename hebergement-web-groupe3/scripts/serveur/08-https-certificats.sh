#!/bin/bash
# ÉTAPE 8 — Certificat HTTPS de test avec mkcert (autorité locale).
# Responsable : Selle   |   Usage : sudo bash scripts/serveur/08-https-certificats.sh
# En production avec un vrai domaine public : certbot --apache -d www.exemple.cm
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

apt-get install -y mkcert libnss3-tools
export CAROOT=/root/mkcert-ca
mkdir -p "$CAROOT"; chmod 700 "$CAROOT"
mkcert -install >/dev/null 2>&1 || true   # crée l'autorité si absente + l'ajoute au magasin du serveur
TMP=$(mktemp -d)
( cd "$TMP" && mkcert -cert-file iuc.pem -key-file iuc-key.pem \
    "$DOMAINE_VITRINE" "$DOMAINE_PORTAIL" "$IP_PRIVEE" localhost 127.0.0.1 )
install -m 644 "$TMP/iuc.pem" /etc/ssl/certs/iuc.pem
install -m 640 -g ssl-cert "$TMP/iuc-key.pem" /etc/ssl/private/iuc.key 2>/dev/null \
  || install -m 600 "$TMP/iuc-key.pem" /etc/ssl/private/iuc.key
rm -rf "$TMP"

# L'autorité est aussi ajoutée au système pour que curl/Netdata fassent confiance aux sites
cp "$CAROOT/rootCA.pem" /usr/local/share/ca-certificates/iuc-mkcert.crt
update-ca-certificates >/dev/null

# Copie de l'autorité PUBLIQUE à distribuer aux postes (jamais rootCA-key.pem !)
install -m 644 "$CAROOT/rootCA.pem" /var/www/rootCA-iuc.pem
ok "Certificat installé. Valide jusqu'au :"
openssl x509 -in /etc/ssl/certs/iuc.pem -noout -enddate -ext subjectAltName
cat <<EOF

Distribuer l'autorité aux 5 postes (pour le cadenas sans avertissement) :
  depuis son PC :  scp NOM@IP_SERVEUR:/var/www/rootCA-iuc.pem .
  - Windows : double-clic > Installer le certificat > Ordinateur local >
              "Autorités de certification racines de confiance"
  - macOS   : Trousseau d'accès > Système > glisser le fichier > "Toujours approuver"
  - Linux   : sudo cp rootCA-iuc.pem /usr/local/share/ca-certificates/iuc.crt && sudo update-ca-certificates
  - Firefox : Paramètres > Certificats > Autorités > Importer (Firefox a son propre magasin)
NE JAMAIS copier $CAROOT/rootCA-key.pem
EOF
journal_changement "Certificat mkcert pour $DOMAINE_VITRINE et $DOMAINE_PORTAIL"
