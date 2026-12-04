#!/bin/bash
# ÉTAPE 12 — Compte SFTP enfermé (chroot) pour déposer des fichiers sur le site vitrine.
# Responsable : Obato   |   Usage : sudo bash scripts/serveur/12-sftp.sh
# Prérequis : cles-publiques/depot-vitrine.pub (clé dédiée, créée par Obato)
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config
CLE="$KIT_DIR/cles-publiques/$SFTP_USER.pub"
[ -s "$CLE" ] || fail "Clé absente : $CLE  (ssh-keygen -t ed25519 -f depot-vitrine puis copier le .pub)"
[ -d /var/www/vitrine/public ] || fail "Lancer d'abord l'étape 6"

getent group sftpweb >/dev/null || groupadd sftpweb
id "$SFTP_USER" >/dev/null 2>&1 || \
  useradd -M -d /var/www/vitrine -s /usr/sbin/nologin -G sftpweb,www-data "$SFTP_USER"

# Le chroot (/var/www/vitrine) doit appartenir à root et ne pas être modifiable par d'autres
chown root:root /var/www/vitrine && chmod 755 /var/www/vitrine
# Seul le dossier des médias est modifiable (groupe www-data, bit setgid pour garder le groupe)
install -d -o www-data -g www-data -m 2775 /var/www/vitrine/public/wp-content/uploads

install -d -m 755 /etc/ssh/cles
install -m 644 "$CLE" "/etc/ssh/cles/$SFTP_USER"
install -m 644 "$KIT_DIR/configs/ssh/20-sftp.conf" /etc/ssh/sshd_config.d/20-sftp.conf
sshd -t || { rm -f /etc/ssh/sshd_config.d/20-sftp.conf; fail "Config SSH invalide : annulée"; }
systemctl reload ssh

ok "SFTP prêt. Test depuis le PC d'Obato :"
cat <<EOF
   sftp -i ~/.ssh/depot-vitrine $SFTP_USER@$DOMAINE_VITRINE
   sftp> cd public/wp-content/uploads
   sftp> put test.txt
   sftp> ls
 Preuve que le shell est refusé (F7) :
   ssh -i ~/.ssh/depot-vitrine $SFTP_USER@$DOMAINE_VITRINE    -> "This service allows sftp connections only."
EOF
journal_changement "Compte SFTP $SFTP_USER (chroot /var/www/vitrine)"
