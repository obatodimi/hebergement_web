#!/bin/bash
# =====================================================================
#  panne.sh — Scénarios de panne pour la soutenance (à lancer SUR LE SERVEUR)
#
#  Usage : sudo bash panne.sh <numéro> <declencher|diagnostiquer|reparer>
#    1  Service web arrêté          (Pelmbia)
#    2  Site vitrine supprimé       (Tayouo)
#    3  Force brute SSH             (Tchinda)  -> attaque lancée depuis un PC : tests/test-fail2ban.sh
#    4  Pic de connexions           (Selle + Tchinda) -> charge lancée depuis un PC : tests/test-charge.sh
#    5  Disque saturé (variante)    (Tayouo)
#
#  AVANT CHAQUE RÉPÉTITION : snapshot de la VM + sudo sauvegarde.sh demo-ref
#  APRÈS : sudo demo-reset.sh
# =====================================================================
set -uo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Lancer avec sudo"; exit 1; }
N="${1:-}"; A="${2:-}"
source /etc/iuc/sauvegarde.conf 2>/dev/null || DOMAINES="vitrine.local portail.local"
chrono_debut() { date +%s > /tmp/panne-$N.debut; echo ">>> Chronomètre lancé à $(date +%T)"; }
chrono_fin()   { local d; d=$(( $(date +%s) - $(cat /tmp/panne-$N.debut 2>/dev/null || date +%s) ));
                 printf ">>> Résolu en %d min %02d s\n" $((d/60)) $((d%60));
                 echo "$(date '+%F %T') panne $N résolue en ${d}s" >> /var/log/pannes-demo.log; }
titre() { echo; echo "==================== $* ===================="; }
etat_sites() { for d in $DOMAINES; do printf "  https://%-16s -> HTTP %s\n" "$d/" \
               "$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "https://$d/" || echo 000)"; done; }

case "$N:$A" in
# ---------------------------------------------------------------- 1
1:declencher)   titre "PANNE 1 : arrêt du service web"
                systemctl stop apache2; chrono_debut; etat_sites
                echo "Attendre l'alerte (≤ 5 min) ou lancer : sudo verif-sante.sh" ;;
1:diagnostiquer) titre "Diagnostic"
                systemctl status apache2 --no-pager | head -5
                journalctl -u apache2 -n 10 --no-pager
                ss -tlnp | grep -E ':(80|443)\b' || echo "  -> plus rien n'écoute sur 80/443"
                apache2ctl configtest ;;
1:reparer)      titre "Réparation"
                apache2ctl configtest && systemctl start apache2; etat_sites; chrono_fin ;;
# ---------------------------------------------------------------- 2
2:declencher)   titre "PANNE 2 : suppression accidentelle du site vitrine"
                ls -td /backup/20* >/dev/null 2>&1 || { echo "Aucune sauvegarde : ARRÊT"; exit 1; }
                echo "Dernière sauvegarde : $(ls -td /backup/20* | head -1)"
                # On DÉPLACE au lieu de supprimer (filet de sécurité pendant la démo)
                mv /var/www/vitrine/public "/root/vitrine-public-supprime-$(date +%H%M%S)"
                chrono_debut; etat_sites ;;
2:diagnostiquer) titre "Diagnostic"
                ls -la /var/www/vitrine/ ; tail -n 5 /var/log/apache2/vitrine_error.log
                sudo restauration.sh --liste ;;
2:reparer)      titre "Restauration depuis la dernière sauvegarde"
                /usr/local/bin/restauration.sh derniere vitrine --oui; chrono_fin ;;
# ---------------------------------------------------------------- 3
3:declencher)   echo "Depuis le PC désigné : bash tests/test-fail2ban.sh IP_DU_SERVEUR" ;;
3:diagnostiquer) titre "Analyse des journaux SSH et de Fail2ban"
                journalctl -u ssh --since "-15min" --no-pager | grep -Ei 'invalid user|failed|refused' | tail -15
                echo; echo "Top des IP fautives :"
                journalctl -u ssh --since "-15min" --no-pager | grep -oE 'from [0-9a-f.:]+' | sort | uniq -c | sort -rn | head
                fail2ban-client status sshd
                nft list table inet f2b-table 2>/dev/null | grep -A3 'addr-set' | head -10 ;;
3:reparer)      titre "Débannissement (après la démonstration)"
                read -r -p "IP à débannir : " IP; fail2ban-client set sshd unbanip "$IP"; fail2ban-client status sshd ;;
# ---------------------------------------------------------------- 4
4:declencher)   echo "Depuis un PC : bash tests/test-charge.sh $(echo "$DOMAINES" | cut -d' ' -f1) avant" ;;
4:diagnostiquer) titre "Observation pendant la charge (Ctrl+C pour quitter)"
                echo "Netdata : http://localhost:19999 (tunnel SSH)"; sleep 2
                top -b -d 2 -n 5 | grep -E '^(top|%Cpu|MiB Mem)|apache2|mariadbd' ;;
4:reparer)      echo "Appliquer les optimisations : sudo bash scripts/serveur/14-durcissement-performance.sh"
                echo "puis relancer la même mesure : bash tests/test-charge.sh ... apres" ;;
# ---------------------------------------------------------------- 5
5:declencher)   titre "PANNE 5 : disque saturé (simulation contrôlée)"
                LIBRE_K=$(df -k --output=avail / | tail -1); TOTAL_K=$(df -k --output=size / | tail -1)
                CIBLE_K=$(( TOTAL_K * (SEUIL_DISQUE + 3) / 100 ))       # dépasser le seuil de 3 %
                UTIL_K=$(( TOTAL_K - LIBRE_K )); A_REMPLIR=$(( CIBLE_K - UTIL_K ))
                MARGE_K=$(( 1024 * 1024 ))                               # toujours garder 1 Go libre
                [ "$A_REMPLIR" -gt 0 ] || { echo "Disque déjà au-dessus du seuil"; exit 0; }
                [ $(( LIBRE_K - A_REMPLIR )) -gt "$MARGE_K" ] || A_REMPLIR=$(( LIBRE_K - MARGE_K ))
                fallocate -l "${A_REMPLIR}K" /var/tmp/remplissage-demo.bin
                chrono_debut; df -h /
                echo "Lancer : sudo verif-sante.sh  -> alerte « disque plein »" ;;
5:diagnostiquer) titre "Où est passé l'espace ?"
                df -h; du -xsh /var/* 2>/dev/null | sort -h | tail -5
                find / -xdev -type f -size +500M -exec ls -lh {} \; 2>/dev/null ;;
5:reparer)      rm -f /var/tmp/remplissage-demo.bin; df -h /; /usr/local/bin/verif-sante.sh; chrono_fin ;;
*) sed -n '2,17p' "$0" ;;
esac
