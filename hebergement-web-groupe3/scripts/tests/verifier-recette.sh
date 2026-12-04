#!/bin/bash
# =====================================================================
#  verifier-recette.sh — Vérifie automatiquement F1 à F12 sur le serveur et produit
#  un fichier de preuves daté à joindre au rapport de tests.
#  Usage : sudo bash scripts/tests/verifier-recette.sh
#  Résultat : /root/recette-AAAA-MM-JJ_HHMM.txt
# =====================================================================
[ "$(id -u)" -eq 0 ] || { echo "Lancer avec sudo"; exit 1; }
KIT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
# shellcheck disable=SC1091
source "$KIT_DIR/config.env"
OUT="/root/recette-$(date +%F_%H%M).txt"
OKN=0; KON=0
exec > >(tee "$OUT") 2>&1

t() { # t "F?" "description" commande...
  local ref="$1" desc="$2"; shift 2
  if "$@" >/dev/null 2>&1; then echo "  [OK]  $ref $desc"; OKN=$((OKN+1))
  else echo "  [KO]  $ref $desc"; KON=$((KON+1)); fi
}
section() { echo; echo "---- $* ----"; }
code() { curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$1"; }

echo "RECETTE $(hostname) — $(date '+%F %T') — par ${SUDO_USER:-root}"

section "F1 SSH par clés, IP fixe, nom d'hôte"
t F1 "nom d'hôte = $HOSTNAME_SRV" test "$(hostname)" = "$HOSTNAME_SRV"
t F1 "IP fixe $IP_PRIVEE" bash -c "ip -br a | grep -q '$IP_PRIVEE'"
t F1 "root refusé en SSH" bash -c "sshd -T | grep -qx 'permitrootlogin no'"
t F1 "mots de passe refusés" bash -c "sshd -T | grep -qx 'passwordauthentication no'"
for m in $MEMBRES; do t F1 "clé installée pour $m" test -s "/home/$m/.ssh/authorized_keys"; done
sshd -T | grep -Ei '^(permitrootlogin|passwordauthentication|allowgroups)'

section "F2 Serveur web"
t F2 "apache2 actif" systemctl is-active --quiet apache2
t F2 "apache2 démarre au boot" systemctl is-enabled --quiet apache2
t F2 "mariadb actif + au boot" bash -c "systemctl is-active --quiet mariadb && systemctl is-enabled --quiet mariadb"

section "F3 Deux hôtes virtuels"
apache2ctl -S 2>&1 | grep -E 'namevhost'
t F3 "vhost $DOMAINE_VITRINE" bash -c "apache2ctl -S 2>&1 | grep -q 'namevhost $DOMAINE_VITRINE'"
t F3 "vhost $DOMAINE_PORTAIL" bash -c "apache2ctl -S 2>&1 | grep -q 'namevhost $DOMAINE_PORTAIL'"

section "F4 Un utilisateur de base par application"
mariadb -e "SELECT User,Host FROM mysql.user WHERE User LIKE '%_user';"
t F4 "$DB_VITRINE_USER limité à $DB_VITRINE" bash -c "mariadb -N -e \"SHOW GRANTS FOR '$DB_VITRINE_USER'@'localhost'\" | grep -q '$DB_VITRINE'"
t F4 "$DB_PORTAIL_USER sans DROP/ALTER" bash -c "! mariadb -N -e \"SHOW GRANTS FOR '$DB_PORTAIL_USER'@'localhost'\" | grep -Eq 'ALL PRIVILEGES|DROP'"
t F4 "MariaDB n'écoute qu'en local" bash -c "ss -tln | grep ':3306' | grep -q '127.0.0.1'"

section "F5 Noms de domaine"
t F5 "$DOMAINE_VITRINE résolu" getent hosts "$DOMAINE_VITRINE"
t F5 "$DOMAINE_PORTAIL résolu" getent hosts "$DOMAINE_PORTAIL"

section "F6 HTTPS"
for d in $DOMAINE_VITRINE $DOMAINE_PORTAIL; do
  t F6 "http://$d redirige (301)" test "$(code "http://$d/")" = 301
  t F6 "https://$d répond 200" test "$(code "https://$d/")" = 200
done
openssl x509 -in /etc/ssl/certs/iuc.pem -noout -enddate

section "F7 SFTP"
t F7 "compte $SFTP_USER sans shell" bash -c "getent passwd $SFTP_USER | grep -q nologin"
t F7 "chroot appartient à root" bash -c "stat -c %U /var/www/vitrine | grep -qx root"
t F7 "règle Match sftpweb active" bash -c "sshd -T -C user=$SFTP_USER,host=x,addr=127.0.0.1 | grep -q 'chrootdirectory'"

section "F8 Pare-feu"
ufw status verbose | head -12
t F8 "UFW actif" bash -c "ufw status | grep -q 'Status: active'"
t F8 "seulement 22,80,443 autorisés" bash -c "[ \"\$(ufw status | grep ALLOW | grep -vE '^(22|80|443)/tcp' | wc -l)\" = 0 ]"
echo "Services en écoute :"; ss -tlnp | awk 'NR>1{print "   "$4, $6}'
t F8 "Netdata 19999 non exposé" bash -c "! ss -tln | grep ':19999' | grep -vq '127.0.0.1'"

section "F9 Moindre privilège"
echo "Membres de sudo : $(getent group sudo | cut -d: -f4)"
t F9 "www-data sans shell" bash -c "getent passwd www-data | grep -q nologin"
t F9 "wp-config.php non lisible par les autres" bash -c "[ \$(stat -c %a /var/www/vitrine/public/wp-config.php) -le 640 ]"
t F9 "stockage du portail hors de public/" test -d /var/www/portail/stockage
t F9 "secrets lisibles par root seul" bash -c "[ \$(stat -c %a /root/secrets-iuc) = 700 ]"

section "F10 Supervision"
t F10 "netdata actif" systemctl is-active --quiet netdata
t F10 "contrôle de santé planifié" grep -q verif-sante /etc/cron.d/iuc
echo "Dernières alertes :"; tail -n 5 /var/log/alertes-iuc.log 2>/dev/null

section "F11 Sauvegarde et restauration"
t F11 "/backup monté" mountpoint -q /backup
t F11 "cron de sauvegarde" grep -q sauvegarde.sh /etc/cron.d/iuc
t F11 "sauvegarde < 26 h" bash -c "[ \$(( (\$(date +%s) - \$(cat /var/lib/iuc/derniere-sauvegarde)) / 3600 )) -le 26 ]"
ls -1d /backup/20* 2>/dev/null | tail -3
echo "Restaurations chronométrées :"; cat /var/log/restaurations.log 2>/dev/null | tail -3

section "F12 Mises à jour"
t F12 "unattended-upgrades actif" systemctl is-active --quiet unattended-upgrades
t F12 "mises à jour auto activées" grep -q 'Unattended-Upgrade "1"' /etc/apt/apt.conf.d/20auto-upgrades
echo "Paquets en attente : $(apt list --upgradable 2>/dev/null | grep -c upgradable)"

section "Sécurité complémentaire"
t SEC "fail2ban actif (sshd)" bash -c "fail2ban-client status sshd"
t SEC "en-tête HSTS" bash -c "curl -sI https://$DOMAINE_VITRINE/ | grep -qi strict-transport"
t SEC "version Apache masquée" bash -c "! curl -sI https://$DOMAINE_VITRINE/ | grep -qi 'server: apache/'"

echo; echo "BILAN : $OKN OK, $KON KO — preuves enregistrées dans $OUT"
echo "F13 (pannes) : voir /var/log/pannes-demo.log et les vidéos de répétition."
