---
title: "Guide d'administration"
subtitle: "Serveur web srv-iuc — exploitation quotidienne, sauvegarde, restauration et incidents"
author: "Groupe 3 — rédaction : TAYOUO TALA Yan Coling, avec une page de chaque membre"
date: "IUC Douala · Licence 3 Informatique · Janvier 2027"
---

> Ce guide permet au service informatique de reprendre le serveur **sans l'équipe projet**. Les mots de passe ne figurent pas ici : ils sont remis séparément (gestionnaire de mots de passe). Remplacer chaque **[À COMPLÉTER]**.

# 1. Fiche d'identité du serveur

| Élément | Valeur |
|---|---|
| Nom d'hôte | srv-iuc |
| Système | Debian 12 [À COMPLÉTER : version exacte] |
| Emplacement | VM sur le PC [À COMPLÉTER : propriétaire] ; PC de secours : [À COMPLÉTER] |
| Adresse locale fixe | 192.168.56.10 (réseau privé hôte) |
| Adresse VPN | [À COMPLÉTER : 100.x.y.z] (Tailscale, tailnet « [À COMPLÉTER] ») |
| Sites | https://vitrine.local (WordPress) · https://portail.local (PHP) |
| Bases | vitrine_db (vitrine_user) · portail_db (portail_user) |
| Disques | / (25 Go) · /backup (15 Go, 2e disque, UUID dans /etc/fstab) |
| Administrateurs | obato, pelmbia, selle, tayouo, tchinda (sudo) |
| Alertes | groupe Telegram « [À COMPLÉTER] » |

## 1.1 Où se trouve quoi

| Élément | Emplacement |
|---|---|
| Sites | `/var/www/vitrine/public`, `/var/www/portail/{public,app,stockage}` |
| Configuration Apache | `/etc/apache2/sites-available/{vitrine,portail}.conf`, `/etc/apache2/conf-available/zz-durcissement.conf` |
| PHP | `/etc/php/8.2/apache2/conf.d/99-iuc.ini` |
| MariaDB | `/etc/mysql/mariadb.conf.d/60-iuc.cnf` |
| SSH / SFTP | `/etc/ssh/sshd_config.d/10-securite.conf`, `20-sftp.conf`, clés SFTP dans `/etc/ssh/cles/` |
| Fail2ban | `/etc/fail2ban/jail.local`, filtres dans `/etc/fail2ban/filter.d/` |
| Certificat | `/etc/ssl/certs/iuc.pem`, `/etc/ssl/private/iuc.key`, autorité dans `/root/mkcert-ca` |
| Scripts d'exploitation | `/usr/local/bin/{sauvegarde,restauration,alerte,verif-sante,maj-hebdo,demo-reset}.sh` |
| Configuration des scripts | `/etc/iuc/sauvegarde.conf` |
| Tâches planifiées | `/etc/cron.d/iuc` |
| Secrets générés | `/root/secrets-iuc/` (root uniquement) |
| Sauvegardes | `/backup/AAAA-MM-JJ_HHMMSS/`, export chiffré dans `/backup/export/` |
| Journaux | `/var/log/apache2/*`, `/var/log/portail/auth.log`, `/var/log/sauvegarde.log`, `/var/log/alertes-iuc.log`, `/var/log/restaurations.log`, `journalctl` |

# 2. Se connecter

```bash
ssh srv                       # raccourci défini dans ~/.ssh/config du poste
tmux                          # avant toute opération longue (tmux attach pour revenir)
who                           # qui d'autre est connecté ?
```

Tableau de bord Netdata : `ssh srv` ouvre aussi le tunnel ; navigateur → `http://localhost:19999`.

**Règles de travail à plusieurs** : annoncer dans le groupe « je prends Apache jusqu'à 20 h » ; une seule personne par service ; `sudo cp fichier fichier.bak` avant de modifier ; tester (`apache2ctl configtest`, `sshd -t`, `fail2ban-client -t`) avant de recharger ; noter chaque changement dans `CHANGELOG.md` le jour même ; demander un snapshot avant toute action risquée.

# 3. Tâches courantes

## 3.1 Chaque jour (5 minutes)

| Contrôle | Commande | Attendu |
|---|---|---|
| Alertes reçues ? | groupe Telegram, `tail /var/log/alertes-iuc.log` | aucune « PANNE » non résolue |
| Sauvegarde de la veille | `tail -3 /var/log/sauvegarde.log` | « sauvegarde OK » |
| Sites | `curl -sI https://vitrine.local https://portail.local \| grep HTTP` | 200 |
| Disques | `df -h / /backup` | < 85 % |
| Services | `systemctl --failed` | 0 unité en échec |
| Tentatives d'intrusion | `sudo fail2ban-client status sshd` | à titre d'information |

## 3.2 Chaque semaine (samedi, après la réunion)

1. `sudo maj-hebdo.sh` : sauvegarde, mise à jour Debian, WordPress (cœur mineur, extensions, thèmes), contrôle, indication de redémarrage.
2. Si `/var/run/reboot-required` existe : prévenir le groupe puis `sudo reboot` ; vérifier ensuite les sites.
3. Dimanche : copie hors site depuis le PC de Tayouo (ou Pelmbia) : `bash scripts/poste/recuperer-sauvegarde.sh`, puis dépôt du fichier `.gpg` sur le stockage en ligne.
4. Export OVA (ou copie du disque virtuel) de la VM vers le PC de secours.
5. Lire les journaux d'erreurs : `sudo tail -50 /var/log/apache2/*_error.log`.

## 3.3 Chaque mois

1. **Test de restauration** dans une VM d'entraînement (ou sur le serveur, de nuit) : `sudo restauration derniere vitrine`, noter la durée.
2. Vérifier qu'une copie hors site se déchiffre : `gpg --decrypt sauvegarde-XXX.tar.gpg | tar -tvf - | head`.
3. Revue des comptes : `getent group sudo sshusers sftpweb` ; supprimer les comptes inutiles, retirer les clés perdues.
4. Revue des journaux : top des IP (`awk '{print $1}' /var/log/apache2/vitrine_access.log | sort | uniq -c | sort -rn | head`), erreurs 4xx/5xx.
5. Date d'expiration du certificat : `openssl x509 -in /etc/ssl/certs/iuc.pem -noout -enddate`.
6. `sudo bash scripts/tests/verifier-recette.sh` : tout doit être OK.

# 4. Gérer les services

| Action | Commande |
|---|---|
| État | `systemctl status apache2` (mariadb, ssh, fail2ban, netdata, cron) |
| Démarrer / arrêter | `sudo systemctl start apache2` / `stop` |
| Recharger sans couper | `sudo apache2ctl configtest && sudo systemctl reload apache2` |
| Activer au démarrage | `sudo systemctl enable apache2` |
| Journal d'un service | `sudo journalctl -u apache2 --since today` |
| Ports en écoute | `sudo ss -tlnp` |

# 5. Utilisateurs et droits

**Ajouter un administrateur** :

```bash
sudo adduser nouveau
sudo usermod -aG sudo,sshusers nouveau
sudo install -d -m 700 -o nouveau -g nouveau /home/nouveau/.ssh
sudo nano /home/nouveau/.ssh/authorized_keys      # coller SA clé publique
sudo chown nouveau:nouveau /home/nouveau/.ssh/authorized_keys
sudo chmod 600 /home/nouveau/.ssh/authorized_keys
```

**Retirer un accès (départ, clé perdue)** : `sudo deluser nouveau sshusers` puis vider `authorized_keys` ; ou `sudo usermod -L -e 1 nouveau` pour bloquer le compte.

**Ajouter un compte SFTP** : créer la clé, la copier dans `/etc/ssh/cles/NOM`, puis `sudo useradd -M -d /var/www/vitrine -s /usr/sbin/nologin -G sftpweb,www-data NOM`.

**Mot de passe d'un étudiant du portail** (exemple, données fictives) :

```bash
H=$(php -r 'echo password_hash("NouveauMdp!2027", PASSWORD_DEFAULT);')
sudo mariadb portail_db -e "UPDATE etudiants SET mdp_hash='$H' WHERE matricule='IUC24001';"
```

# 6. Sauvegarde et restauration

## 6.1 Fonctionnement

| Élément | Valeur |
|---|---|
| Déclenchement | cron, chaque jour à 20 h (`/etc/cron.d/iuc`) + manuel |
| Contenu | `vitrine_db.sql.gz`, `portail_db.sql.gz`, `vitrine.tar.gz`, `portail.tar.gz`, `configs.tar.gz`, `INFO.txt`, `SHA256SUMS` |
| Rétention | 7 jours ; dossiers nommés (`demo-ref`, `avant-maj-*`) conservés |
| Hors site | `/backup/export/*.tar.gpg` (AES-256), récupéré chaque dimanche |
| Objectifs | RPO 24 h · RTO 30 min |
| Journaux | `/var/log/sauvegarde.log`, `/var/log/restaurations.log` |

## 6.2 Commandes

```bash
sudo sauvegarde                                 # sauvegarde immédiate
sudo sauvegarde avant-intervention              # sauvegarde nommée, jamais supprimée automatiquement
sudo restauration --liste                       # liste des sauvegardes
sudo restauration derniere vitrine              # site vitrine : fichiers + base
sudo restauration 2027-01-10_200000 portail     # portail à une date donnée
sudo restauration derniere bases                # les deux bases seulement
sudo restauration derniere configs              # configurations
```

Le script vérifie les empreintes SHA-256, met l'état actuel de côté (`/var/www/SITE.avant-restauration.HHMMSS`, à supprimer une fois le site vérifié), restaure, recharge Apache, teste les sites et affiche la durée.

## 6.3 Restaurer depuis la copie hors site (serveur perdu)

1. Réinstaller Debian 12 et rejouer les étapes 1 à 9 du guide pas à pas (ou importer l'OVA sur le PC de secours).
2. Copier le fichier `.gpg` sur le serveur, puis :
   `gpg --decrypt sauvegarde-XXX.tar.gpg | sudo tar -xf - -C /backup`
3. `sudo restauration XXX tout` puis `sudo restauration XXX configs` si nécessaire, `sudo systemctl restart apache2 ssh fail2ban`.

# 7. Supervision et alertes

| Outil | Ce qu'il surveille | Accès |
|---|---|---|
| Netdata | CPU, RAM, disques, réseau, Apache, MariaDB, disponibilité HTTPS des 2 sites | tunnel SSH → http://localhost:19999 |
| verif-sante.sh (5 min) | sites (HTTP), apache2, mariadb, ssh, fail2ban, remplissage des disques (seuil 85 %), âge de la sauvegarde (> 26 h) | alerte Telegram + `wall` + `/var/log/alertes-iuc.log` |
| sauvegarde.sh | échec de sauvegarde, /backup non monté, espace insuffisant | alerte Telegram |

Tester la chaîne d'alerte : `sudo alerte.sh "test"`. Modifier les seuils ou le jeton Telegram : `/etc/iuc/sauvegarde.conf`.

# 8. Mises à jour

| Quoi | Quand | Comment |
|---|---|---|
| Correctifs de sécurité Debian | chaque jour, automatique | unattended-upgrades (journal : `/var/log/unattended-upgrades/`) |
| Mise à jour complète | samedi | `sudo maj-hebdo.sh` |
| WordPress, extensions, thèmes | samedi (dans maj-hebdo) | WP-CLI |
| Redémarrage | après une mise à jour du noyau | manuel, créneau annoncé |
| Debian 13 | à planifier | test sur un clone de la VM, sauvegarde avant |

# 9. Gestion des incidents

## 9.1 Méthode

![Méthode de diagnostic](../../diagrammes/images/10-methode-incident.png){width=75%}

1. Ne pas enchaîner les commandes au hasard. Noter l'heure, le message exact, la dernière modification.
2. Vérifier dans l'ordre : machine allumée → réseau/VPN → service → configuration → journaux → disque et mémoire.
3. 30 min sans progrès : demander de l'aide. 1 h : le coordinateur désigne le suppléant. 48 h : le professeur.
4. Corriger, vérifier, documenter (fiche + CHANGELOG).

## 9.2 Fiches réflexes

| Symptôme | Cause probable | Action |
|---|---|---|
| Serveur injoignable | PC hôte éteint, VPN coupé | appeler l'hôte ; `tailscale status` ; console de la VM |
| Plus d'accès SSH | UFW, sshd, bannissement | console : `ufw status`, `sshd -t`, `fail2ban-client status sshd`, `fail2ban-client set sshd unbanip IP` |
| Permission denied (publickey) | clé, droits, groupe | `ssh -v` ; droits 700 sur `.ssh`, 600 sur `authorized_keys` ; `id NOM` (groupe sshusers ?) |
| Apache ne démarre pas | erreur de configuration | `apache2ctl configtest` ; `journalctl -u apache2` ; restaurer le `.bak` |
| Erreur 403 | droits, DocumentRoot | `namei -l /var/www/vitrine/public/index.php` ; journal d'erreurs du site |
| Erreur 500 | PHP ou base | `tail /var/log/apache2/portail_error.log` ; `systemctl status mariadb` |
| Site vide / 404 | fichiers supprimés | `sudo restauration derniere vitrine` |
| Nom de site introuvable | fichier hosts du poste | vérifier l'adresse (Tailscale à distance, 192.168.56.10 en local) |
| Disque plein | journaux, sauvegardes, fichier géant | `df -h` ; `sudo du -xsh /var/* /backup/* \| sort -h` ; supprimer `*.avant-restauration.*` |
| Site lent | CPU / mémoire | Netdata ; `top` ; `free -h` ; journal lent MariaDB `/var/log/mysql/lent.log` |
| Sauvegarde échouée | /backup non monté, espace | `mountpoint /backup` ; `sudo mount -a` ; `tail /var/log/sauvegarde.log` |
| VM ne démarre plus | coupure, disque abîmé | dernier snapshot, sinon OVA sur le PC de secours + dernière sauvegarde |
| Secret publié par erreur (Git, WhatsApp) | oubli | **changer le secret immédiatement** (effacer le message ne suffit pas) |

## 9.3 Changer un mot de passe de base de données

```bash
NOUVEAU=$(openssl rand -base64 24 | tr -d '/+=' | cut -c1-24)
sudo mariadb -e "ALTER USER 'portail_user'@'localhost' IDENTIFIED BY '$NOUVEAU';"
sudo sed -i "s|'db_pass' => '.*'|'db_pass' => '$NOUVEAU'|" /var/www/portail/app/config.local.php
echo "$NOUVEAU" | sudo tee /root/secrets-iuc/db_portail >/dev/null
# vitrine : sudo -u www-data wp --path=/var/www/vitrine/public config set DB_PASSWORD "$NOUVEAU"
```

# 10. Pages des membres

## 10.1 Système, réseau, accès — Pelmbia

Se dépanner sans SSH : ouvrir la console de la VM sur le PC hôte, se connecter avec son compte, `sudo ufw status`, `sudo sshd -t`. Modifier une règle de pare-feu : `sudo ufw allow PORT/tcp` (jamais sans décision du groupe), `sudo ufw delete allow PORT/tcp`. Vérifier les services exposés : `sudo ss -tlnp` (tout ce qui n'est pas sur 127.0.0.1 est joignable).

## 10.2 Web, bases, HTTPS — Selle

Recharger Apache, restaurer un hôte virtuel (`sudo cp vitrine.conf.bak.* vitrine.conf`), lister les hôtes (`apache2ctl -S`), vérifier les droits SQL (`SHOW GRANTS`), renouveler le certificat de test (`sudo bash scripts/serveur/08-https-certificats.sh`), redéployer le portail après une modification du code (`sudo bash scripts/serveur/11-portail.sh`).

## 10.3 SFTP et noms — Obato

Créer un compte SFTP (§ 5), tester (`sftp -i cle NOM@vitrine.local`), mettre à jour le fichier hosts d'un poste (`scripts/poste/configurer-poste*.sh`).

## 10.4 Sécurité et performance — Tchinda

Débannir (`sudo fail2ban-client set PRISON unbanip IP`), voir toutes les IP bannies (`sudo fail2ban-client banned`), tester un filtre (`sudo fail2ban-regex /var/log/portail/auth.log portail-auth`), vérifier les en-têtes (`curl -kI https://vitrine.local`), relancer une mesure de charge depuis un poste (`bash scripts/tests/test-charge.sh vitrine.local controle`).

# 11. Contacts et suppléants

| Domaine | Titulaire | Suppléant |
|---|---|---|
| Dossier, SFTP, noms | Obato | Tayouo |
| Système, réseau, accès | Pelmbia | Selle |
| Web, bases, HTTPS | Selle | Tchinda |
| Sauvegarde, supervision | Tayouo | Pelmbia |
| Sécurité, performance | Tchinda | Obato |

Téléphones et adresses : [À COMPLÉTER, document séparé non publié].
