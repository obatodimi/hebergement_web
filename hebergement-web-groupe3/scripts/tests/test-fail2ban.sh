#!/bin/bash
# =====================================================================
#  test-fail2ban.sh — Simule une attaque par force brute SSH sur NOTRE serveur
#  À lancer depuis UN SEUL PC désigné (il sera banni 10 min !). Garder la console
#  de la VM ouverte pour débannir : sudo fail2ban-client set sshd unbanip IP
#
#  Usage : bash test-fail2ban.sh <ip_du_serveur>
#  Les mots de passe étant désactivés, on utilise des comptes INEXISTANTS : chaque
#  tentative est refusée et journalisée, ce qui déclenche Fail2ban (maxretry = 4).
# =====================================================================
IP="${1:?IP du serveur}"
echo "Heure de début : $(date +%T)"
for i in 1 2 3 4 5 6 7 8; do
  printf "Tentative %d (pirate%d) : " "$i" "$i"
  if timeout 8 ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no \
       -o UserKnownHostsFile=/dev/null -o PreferredAuthentications=publickey \
       "pirate$i@$IP" true 2>/dev/null; then echo "connecté ?!"
  else
    RC=$?
    if [ $RC -eq 124 ] || [ $RC -eq 255 ] && ! timeout 4 bash -c "</dev/tcp/$IP/22" 2>/dev/null; then
      echo "PORT 22 INJOIGNABLE -> l'adresse est BANNIE ✅"; break
    fi
    echo "refusée"
  fi
  sleep 1
done
echo
echo "Vérification : nc -zv -w3 $IP 22  (doit échouer pendant 10 min)"
echo "Sur le serveur : sudo fail2ban-client status sshd   puis   sudo bash panne.sh 3 diagnostiquer"
