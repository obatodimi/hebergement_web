---
title: "Rapport de tests"
subtitle: "Recette F1 à F13 · sécurité · performance · scénarios de panne"
author: "Groupe 3 — rédaction : TCHINDA MEITANG Junior, avec les preuves de chaque membre"
date: "IUC Douala · Licence 3 Informatique · Janvier 2027"
---

> **Règle du rapport** : chaque résultat est une mesure réelle, datée, avec sa capture ou sa sortie de commande. Les cases **[À COMPLÉTER]** se remplissent pendant les tests ; aucune valeur ne doit être estimée ou recopiée d'un autre groupe. La validation est faite par un autre membre que le responsable.

# 1. Conditions de test

| Élément | Valeur |
|---|---|
| Serveur | srv-iuc, Debian 12 [À COMPLÉTER], 2 vCPU, [À COMPLÉTER] Go RAM |
| PC hôte | [À COMPLÉTER : processeur, RAM, système] |
| Poste de mesure | [À COMPLÉTER : PC, système, version de ab] — toujours le même |
| Réseau de mesure | VPN Tailscale [ou réseau privé hôte] — la mesure inclut le réseau |
| Outils | curl, ab (ApacheBench), ssh, fail2ban-client, scripts du dépôt `scripts/tests/` |
| Période | du [À COMPLÉTER] au [À COMPLÉTER] |

# 2. Plan de recette (exigences F1 à F13)

Preuve automatique : `sudo bash scripts/tests/verifier-recette.sh` (fichier `/root/recette-DATE.txt` joint en annexe).

| Réf. | Exigence | Test et preuve attendue | Resp. | Résultat | Validé par / le |
|---|---|---|---|---|---|
| F1 | SSH par clés, IP fixe, nom d'hôte | `ssh srv` OK ; `ssh root@…` et mot de passe refusés ; `ip a` ; `hostnamectl` | Pelmbia | [À COMPLÉTER] | |
| F2 | Serveur web fonctionnel | `curl -I https://vitrine.local` → 200 ; `systemctl status apache2` actif et activé | Selle | | |
| F3 | Deux sites en hôtes virtuels | `apache2ctl -S` liste les 2 noms sur 80 et 443 | Selle | | |
| F4 | Un utilisateur de base par application | `SHOW GRANTS` : vitrine_user limité à vitrine_db ; portail_user sans DROP/ALTER | Selle | | |
| F5 | Nom de domaine configuré | `ping vitrine.local` sur les 5 postes ; ouverture dans le navigateur | Obato | | |
| F6 | HTTPS actif | cadenas sans avertissement ; `curl -I http://…` → 301 vers https | Selle | | |
| F7 | Transfert sécurisé SFTP | `put` réussi dans uploads ; shell refusé ; écriture hors uploads refusée | Obato | | |
| F8 | Seuls 22, 80, 443 autorisés | `ufw status verbose` ; `ss -tlnp` (3306 et 19999 sur 127.0.0.1) ; `nmap` depuis un poste | Pelmbia | | |
| F9 | Moindre privilège | tableau des comptes ; `stat` sur wp-config.php, stockage, secrets | Pelmbia | | |
| F10 | Supervision | capture Netdata ; capture de l'alerte Telegram reçue (panne puis rétabli) | Tayouo | | |
| F11 | Sauvegarde et restauration | 3 sauvegardes automatiques dans le journal ; restauration chronométrée | Tayouo | | |
| F12 | Politique de mises à jour | `unattended-upgrade --dry-run` ; journal de maj-hebdo | Tayouo | | |
| F13 | Au moins deux pannes | 4 scénarios répétés et chronométrés (§ 5) | Tchinda | | |

Contrôle complémentaire des ports depuis un poste : `nmap -Pn -p 1-1024,3306,19999 100.x.y.z` → seuls 22, 80, 443 doivent être *open*. Résultat : [À COMPLÉTER].

# 3. Tests de sécurité

## 3.1 Force brute SSH (Fail2ban)

Procédure : depuis le PC désigné `bash scripts/tests/test-fail2ban.sh 100.x.y.z` (utilisateurs inexistants, car les mots de passe sont désactivés).

![Déroulement attendu](../../diagrammes/images/09-sequence-fail2ban.png){width=80%}

| Mesure | Attendu | Obtenu |
|---|---|---|
| Nombre de tentatives avant blocage | 4 | [À COMPLÉTER] |
| IP visible dans `fail2ban-client status sshd` | oui | [À COMPLÉTER] |
| Port 22 injoignable depuis l'IP bannie | oui, 10 min | [À COMPLÉTER] |
| Autres membres non affectés | oui | [À COMPLÉTER] |
| Débannissement manuel | `unbanip` fonctionne | [À COMPLÉTER] |
| Lignes du journal analysées | `journalctl -u ssh` : « Invalid user pirateN from … » | capture |

## 3.2 Application (portail et WordPress)

Procédure : `bash scripts/tests/test-securite-portail.sh portail.local` depuis un poste. Résultat obtenu lors de la validation du code dans un environnement Apache de test identique (Apache 2.4, PHP, MariaDB) : **16 contrôles réussis sur 16**. À rejouer sur le serveur du groupe et à joindre : [À COMPLÉTER].

| N° | Attaque simulée | Protection | Attendu | Obtenu sur srv-iuc |
|---|---|---|---|---|
| S1 | Injection SQL `' OR '1'='1` à la connexion | requêtes préparées | connexion refusée | |
| S2 | Formulaire envoyé sans jeton CSRF | jeton vérifié | HTTP 403 | |
| S3 | Connexion légitime (compte fictif) | — | accès aux notes | |
| S4 | Balise `<script>` dans la page des notes | échappement | aucune balise exécutable | |
| S5 | Envoi d'un fichier `.php` | extension + MIME + signature | refusé | |
| S6 | Envoi d'un faux PDF contenant du PHP | type réel + `%PDF-` | refusé | |
| S7 | Accès direct `app/config.local.php`, `stockage/`, `.git/` | DocumentRoot = public, fichiers cachés interdits | 403 / 404 | |
| S8 | `notes.php` sans session | contrôle d'accès | redirection 302 | |
| S9 | Document d'un autre étudiant (`telecharger.php?id=…`) | contrôle du propriétaire | 404 | |
| S10 | 6 mauvais mots de passe sur le portail | limitation applicative + Fail2ban | 429 puis IP bannie | |
| S11 | 7 échecs sur `wp-login.php` | prison wordpress-login | IP bannie 15 min | |
| S12 | En-têtes HSTS, X-Frame-Options, X-Content-Type-Options, CSP | zz-durcissement + vhost | présents | |
| S13 | Version du serveur | ServerTokens Prod | `Server: Apache` sans version | |

## 3.3 Contrôles de configuration

| Contrôle | Commande | Obtenu |
|---|---|---|
| Root SSH refusé | `sshd -T \| grep permitrootlogin` | |
| Mot de passe SSH refusé | `sshd -T \| grep passwordauthentication` | |
| MariaDB local | `ss -tln \| grep 3306` | |
| Netdata local | `ss -tln \| grep 19999` | |
| Intégrité WordPress | `wp core verify-checksums` | |
| Certificat | `openssl s_client -connect vitrine.local:443 -servername vitrine.local </dev/null \| openssl x509 -noout -subject -enddate` | |

# 4. Tests de performance

Procédure : `bash scripts/tests/test-charge.sh vitrine.local ETIQUETTE`, même poste, même réseau, 3 essais par palier, moyenne retenue. Pendant chaque test : CPU et mémoire relevés dans Netdata. Hypothèse « jour des résultats » : 150 connexions simultanées (10 % de 1 500 étudiants).

## 4.1 Site vitrine — avant optimisation (S5)

| Palier | Requêtes | Simultanées | Req/s (moy.) | Temps moyen (ms) | p95 (ms) | Échecs | CPU max | RAM max |
|---|---|---|---|---|---|---|---|---|
| Normal | 500 | 10 | | | | | | |
| Chargé | 1 000 | 50 | | | | | | |
| Résultats | 2 000 | 150 | | | | | | |

## 4.2 Optimisations appliquées une par une

| N° | Optimisation | Commande / fichier | Req/s à 50 simultanées | Gain |
|---|---|---|---|---|
| O0 | Aucune (référence) | — | | — |
| O1 | Compression + cache navigateur | `zz-durcissement.conf` (deflate, expires) | | |
| O2 | OPcache | `99-iuc.ini` | | |
| O3 | Cache de pages WordPress | WP Super Cache | | |
| O4 | Réglage MariaDB | `60-iuc.cnf` (buffer pool) | | |

## 4.3 Site vitrine — après optimisation (S6-S7)

| Palier | Req/s (moy.) | Temps moyen (ms) | p95 (ms) | Échecs | CPU max | RAM max |
|---|---|---|---|---|---|---|
| Normal (500 / 10) | | | | | | |
| Chargé (1 000 / 50) | | | | | | |
| Résultats (2 000 / 150) | | | | | | |

## 4.4 Analyse

[À COMPLÉTER : quelle optimisation apporte le plus ; la VM tient-elle 150 connexions ; goulot observé (CPU, mémoire, PHP, base, réseau VPN) ; limite de la mesure à travers le VPN ; recommandation de dimensionnement pour l'établissement.]

# 5. Scénarios de panne (F13)

Préparation de chaque répétition : snapshot, `sudo sauvegarde demo-ref`, puis `sudo demo-reset.sh` à la fin. Script : `sudo bash scripts/pannes/panne.sh N declencher|diagnostiquer|reparer` (chronomètre intégré, journal `/var/log/pannes-demo.log`).

| N° | Scénario | Resp. | Détection (outil, délai) | Diagnostic | Résolution | Durée rép. 1 | Durée rép. 2 |
|---|---|---|---|---|---|---|---|
| 1 | Service web arrêté | Pelmbia | alerte Telegram « service apache2 arrêté » (≤ 5 min) | `systemctl status`, `journalctl`, `ss -tlnp` | `systemctl start apache2` | | |
| 2 | Site vitrine supprimé | Tayouo | alerte « site vitrine.local répond HTTP 404/403 » | `ls /var/www/vitrine`, journal d'erreurs | `restauration derniere vitrine` | | |
| 3 | Force brute SSH | Tchinda | journal SSH, `fail2ban-client status` | top des IP fautives | bannissement automatique puis `unbanip` | | |
| 4 | Pic de connexions | Selle + Tchinda | temps de réponse, CPU (Netdata) | ab, top | optimisations O1 à O4 | | |
| 5 | Disque saturé (variante) | Tayouo | alerte « disque / plein à N % » | `df -h`, `du`, `find -size +500M` | suppression du fichier | | |

![Restauration après suppression du site (scénario 2)](../../diagrammes/images/08-sequence-restauration.png){width=85%}

# 6. Bilan

| Domaine | Objectif | Atteint ? | Commentaire |
|---|---|---|---|
| Recette F1-F13 | 13/13 | | |
| Sécurité application | 16/16 contrôles | | |
| Performance | 150 simultanés sans échec | | |
| RTO | ≤ 30 min | | |
| RPO | ≤ 24 h | | |

Anomalies restantes et actions : [À COMPLÉTER].

# Annexes

* A. Fichier `/root/recette-DATE.txt` produit par `verifier-recette.sh`.
* B. Fichier `resultats-charge.csv` brut.
* C. Sorties de `test-securite-portail.sh` et `test-fail2ban.sh`.
* D. Captures (sans aucun secret visible).
