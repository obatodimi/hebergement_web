#!/bin/bash
# =====================================================================
#  test-charge.sh — Mesure de performance AVANT / APRÈS optimisation (ab)
#  À lancer DEPUIS UN PC MEMBRE (jamais depuis la VM elle-même), toujours le même
#  PC, le même réseau, la même heure si possible.
#
#  Usage : bash test-charge.sh <domaine> <etiquette>
#     ex : bash test-charge.sh vitrine.local avant
#          bash test-charge.sh vitrine.local apres-opcache
#  Prérequis : ab (Debian/Ubuntu : sudo apt install apache2-utils ; Windows : dans WSL)
#  Résultat  : resultats-charge.csv (une ligne par essai) -> à coller dans le rapport de tests
# =====================================================================
set -euo pipefail
DOM="${1:?domaine}"; ETQ="${2:?etiquette (avant/apres...)}"
URL="https://$DOM/"
CSV="resultats-charge.csv"
command -v ab >/dev/null || { echo "ab manquant : sudo apt install apache2-utils"; exit 1; }
[ -f "$CSV" ] || echo "date;etiquette;url;requetes;concurrence;essai;req_par_s;temps_moyen_ms;p95_ms;echecs;non_2xx" > "$CSV"

# 3 paliers : normal / chargé / jour des résultats (150 = 10 % de 1 500 étudiants)
for P in "500 10" "1000 50" "2000 150"; do
  set -- $P; N=$1; C=$2
  for E in 1 2 3; do
    echo ">> $ETQ : $N requêtes, $C simultanées, essai $E/3"
    OUT=$(ab -n "$N" -c "$C" -s 30 -k "$URL" 2>&1 || true)
    RPS=$(echo "$OUT" | awk '/Requests per second/ {print $4}')
    TM=$(echo "$OUT"  | awk '/Time per request/ && /mean\)$/ {print $4; exit}')
    P95=$(echo "$OUT" | awk '/^  95%/ {print $2}')
    FAIL=$(echo "$OUT" | awk '/Failed requests/ {print $3}')
    NON2=$(echo "$OUT" | awk '/Non-2xx responses/ {print $3}'); NON2=${NON2:-0}
    echo "$(date '+%F %T');$ETQ;$URL;$N;$C;$E;$RPS;$TM;$P95;$FAIL;$NON2" >> "$CSV"
    echo "   $RPS req/s | moyenne $TM ms | p95 $P95 ms | échecs $FAIL | non-2xx $NON2"
    sleep 10   # laisser le serveur se reposer entre deux essais
  done
done
echo; echo "Résultats ajoutés à $CSV. Faire la MOYENNE des 3 essais de chaque palier."
echo "NB : la mesure passe par le VPN : elle inclut le réseau (à préciser dans le rapport)."
