---
title: "Guide pas à pas — du PC vide à la soutenance"
subtitle: "Projet Gestion et hébergement web · IUC · Licence 3 · Groupe 3"
---

# Comment utiliser ce guide

Ce guide suit l'ordre réel du projet. Chaque étape indique **qui** la fait, **où** (ton PC, ta VM d'entraînement ou le serveur commun), **les commandes**, **comment vérifier** et **comment revenir en arrière**.

Règle d'or du CDC, à respecter à chaque étape : *essayer dans sa VM → écrire la fiche → faire relire → appliquer sur le serveur commun → vérifier et noter dans le CHANGELOG*.

Tous les scripts sont dans le dossier `scripts/`. Sur le serveur, ils se lancent depuis le dossier du dépôt cloné, toujours avec `sudo bash scripts/serveur/NN-nom.sh`. Ils sont **relançables** (ils ne cassent rien s'ils sont exécutés deux fois), ils font une copie `.bak` des fichiers qu'ils modifient et ils écrivent une ligne dans `/var/log/iuc-changements.log` à recopier dans `CHANGELOG.md`.

> **Lis chaque script avant de le lancer.** Ils sont commentés ligne par ligne. Le jury peut te demander ce que fait n'importe quelle commande : « je l'ai copiée » n'est pas une réponse acceptable.

| Phase | Étapes | Semaine | Responsable principal |
|---|---|---|---|
| A. Préparer les postes | 0.1 à 0.6 | S1 | Tout le monde |
| B. Créer le serveur | 1 à 5 | S2-S3 | Pelmbia |
| C. Pile web et sites | 6 à 11 | S3-S5 | Selle |
| D. SFTP et noms de domaine | 12 | S3-S5 | Obato |
| E. Sécurité | 13-14 | S4-S6 | Tchinda |
| F. Exploitation | 15 à 18 | S3-S6 | Tayouo |
| G. Tests, pannes, recette | 19 à 22 | S5-S7 | Tchinda + chacun |
| H. Livrables et soutenance | 23-24 | S6-S8 | Obato + chacun |

# Phase A — Préparer les postes (S1, tout le monde)

## 0.1 Inventaire de son PC

* **Linux / macOS** : `bash scripts/poste/inventaire.sh > inventaire-prenom.txt`
* **Windows** : clic droit sur `scripts/poste/inventaire-windows.ps1` → *Exécuter avec PowerShell* (ou `powershell -ExecutionPolicy Bypass -File inventaire-windows.ps1 > inventaire-prenom.txt`)

Envoyer le fichier dans le groupe. Le PC le plus puissant, sur secteur et toujours allumé de 18 h à 22 h devient **le PC hôte** ; un deuxième devient **PC de secours**.

## 0.2 Outils à installer

| Système du poste | Commande |
|---|---|
| Debian, Ubuntu, Mint, Kali | `sudo apt update && sudo apt install git curl openssh-client apache2-utils` |
| Fedora, Rocky, Alma | `sudo dnf install git curl openssh-clients httpd-tools` |
| Arch, Manjaro | `sudo pacman -S --needed git curl openssh apache` |
| Windows 10/11 | Git for Windows, VS Code (+ extension *Remote - SSH*), VirtualBox ; `wsl --install` pour avoir `ab` |
| macOS | `xcode-select --install`, VS Code, UTM (Apple Silicon) ou VirtualBox (Intel) |

Puis : Tailscale (https://tailscale.com/download), KeePassXC ou Bitwarden.

## 0.3 Git et clé SSH personnelle

```bash
git config --global user.name "Prénom Nom"
git config --global user.email "adresse@exemple.com"
git config --global core.autocrlf input
ssh-keygen -t ed25519 -C "prenom@groupe3"     # mettre une phrase de passe
cat ~/.ssh/id_ed25519.pub                      # Windows : type $env:USERPROFILE\.ssh\id_ed25519.pub
```

Envoyer **uniquement le `.pub`** à Pelmbia (il le range dans `cles-publiques/prenom.pub`) et l'ajouter sur GitHub (*Settings → SSH and GPG keys*). Obato crée en plus une clé dédiée au dépôt SFTP : `ssh-keygen -t ed25519 -f ~/.ssh/depot-vitrine`.

## 0.4 Dépôt GitHub (Obato)

1. Créer le dépôt **privé** `hebergement-web`, inviter les 4 autres.
2. Y copier tout le contenu de ce kit (le `.gitignore` fourni empêche d'envoyer secrets, clés privées, bases, `config.env`).
3. Créer le tableau *GitHub Projects* : À faire / En cours / À relire / Terminé.
4. Chacun : `git clone git@github.com:COMPTE/hebergement-web.git` puis premier commit de sa fiche d'inventaire dans `docs/inventaires/`.

## 0.5 VM d'entraînement personnelle

Télécharger l'ISO Debian 12 **netinst** dans https://cdimage.debian.org/cdimage/archive/ (dossier 12.x le plus récent → `amd64/iso-cd`, ou `arm64` pour Mac M1+) avec le fichier `SHA256SUMS`, puis vérifier : `sha256sum -c SHA256SUMS --ignore-missing` (doit afficher OK).

Créer la VM : 2 vCPU, 2 Go RAM, disque 25 Go, carte 1 en NAT, carte 2 en *réseau privé hôte* (VirtualBox : *Host-only Adapter*, réseau 192.168.56.0/24). Installer : nom `essai-prenom`, aucun bureau, cocher seulement **serveur SSH** et **utilitaires usuels**. Après le premier démarrage :

```bash
su -
apt update && apt upgrade -y && apt install -y sudo git
usermod -aG sudo prenom
exit                 # puis se reconnecter
```

Éteindre et prendre le snapshot **« vierge »**. C'est dans cette VM que chacun rejoue d'abord ses scripts.

## 0.6 Tailscale

Un membre crée le *tailnet* (plan gratuit) et invite les autres. Chacun installe Tailscale sur son PC et se connecte. Le serveur le rejoindra à l'étape 2.

# Phase B — Créer et sécuriser le serveur (Pelmbia)

## 1. Installer la VM commune et récupérer le kit

Sur le PC hôte : VM `srv-iuc`, 2 vCPU, **3 à 4 Go** RAM, disque 1 de 25 Go, **disque 2 de 15 Go** (pour `/backup`), carte 1 NAT, carte 2 réseau privé hôte. Installation identique à 0.5 avec le nom `srv-iuc`. Puis, dans la console de la VM :

```bash
sudo apt install -y git
git clone https://github.com/COMPTE/hebergement-web.git   # ou copier le kit par clé USB
cd hebergement-web
cp config.env.exemple config.env
nano config.env          # vérifier IFACE_PRIVEE (voir : ip a), DISQUE_BACKUP (voir : lsblk), MEMBRES
sudo bash scripts/serveur/00-verifier-prerequis.sh
sudo bash scripts/serveur/01-systeme-base.sh
```

**Vérifier** : `hostnamectl` affiche `srv-iuc`, `timedatectl` affiche `Africa/Douala` et `System clock synchronized: yes`.
**Snapshot** de la VM : « système de base ».

## 2. Réseau : IP fixe + Tailscale

Depuis la **console** de la VM (pas en SSH, le réseau redémarre) :

```bash
sudo bash scripts/serveur/02-reseau.sh
curl -fsSL https://tailscale.com/install.sh -o /tmp/tailscale.sh && less /tmp/tailscale.sh
sudo sh /tmp/tailscale.sh && sudo tailscale up     # ouvrir le lien affiché
tailscale ip -4                                     # noter 100.x.y.z et le donner au groupe
```

**Vérifier** : `ip -br a` montre `192.168.56.10/24` sur la 2e carte ; depuis le PC hôte `ping 192.168.56.10` répond ; depuis un autre membre `ping 100.x.y.z` répond.

Chaque membre configure ensuite son poste (fichier hosts + raccourci `ssh srv`) :

* Linux/macOS : `bash scripts/poste/configurer-poste.sh 100.x.y.z prenom`
* Windows (PowerShell **administrateur**) : `powershell -ExecutionPolicy Bypass -File scripts\poste\configurer-poste-windows.ps1 -IP 100.x.y.z -Login prenom`

## 3. Comptes des membres

Copier les 5 clés publiques dans `cles-publiques/` (une par membre, nommée `prenom.pub`), puis :

```bash
sudo bash scripts/serveur/03-comptes-ssh.sh
sudo passwd selle        # mot de passe provisoire pour sudo, à répéter pour chacun
```

**Vérifier** : les 5 membres font `ssh srv` depuis leur PC et confirment dans le groupe. **Ne pas passer à l'étape 4 tant que les 5 n'ont pas confirmé.**

## 4. Durcir SSH

Garder **une session SSH ouverte et la console de la VM** visibles.

```bash
sudo bash scripts/serveur/04-ssh-durcissement.sh
```

**Vérifier** (dans un nouveau terminal) : `ssh srv` fonctionne ; `ssh root@100.x.y.z` → *Permission denied* ; `ssh -o PubkeyAuthentication=no prenom@100.x.y.z` → *Permission denied (publickey)*.
**Revenir en arrière** : dans la console, `sudo rm /etc/ssh/sshd_config.d/10-securite.conf && sudo systemctl reload ssh`.

## 5. Pare-feu

```bash
sudo bash scripts/serveur/05-pare-feu.sh
```

**Vérifier** : `sudo ufw status verbose` montre uniquement 22, 80, 443. `sudo ss -tlnp` : MariaDB et Netdata (plus tard) doivent être sur `127.0.0.1`.
**Snapshot** : « base propre » (jalon S3).

# Phase C — Pile web et sites (Selle)

## 6. Apache, MariaDB, PHP

```bash
sudo bash scripts/serveur/06-pile-web.sh
```

Le script fait l'équivalent non interactif de `mariadb-secure-installation`, force MariaDB à écouter sur `127.0.0.1` et crée `/var/www/vitrine/public` et `/var/www/portail/{public,app,stockage}`. **Noter les versions affichées** dans le dossier technique.

## 7. Bases et utilisateurs dédiés

```bash
sudo bash scripts/serveur/07-bases-de-donnees.sh
sudo cat /root/secrets-iuc/db_vitrine /root/secrets-iuc/db_portail   # → gestionnaire de mots de passe
```

**Preuve F4** : le script affiche `SHOW GRANTS` : `vitrine_user` a tous les droits **sur vitrine_db seulement**, `portail_user` n'a que `SELECT, INSERT, UPDATE, DELETE`.

## 8. Certificat HTTPS

```bash
sudo bash scripts/serveur/08-https-certificats.sh
```

Chaque membre récupère l'autorité **publique** et l'installe sur son poste (instructions affichées par le script) :
`scp srv:/var/www/rootCA-iuc.pem .` → Windows : double-clic → *Installer* → *Autorités de certification racines de confiance* ; Firefox : *Paramètres → Certificats → Importer*.

## 9. Hôtes virtuels

```bash
sudo bash scripts/serveur/09-vhosts.sh
```

**Preuve F3** : `sudo apache2ctl -S` liste `vitrine.local` et `portail.local` sur 80 et 443. Depuis un poste : `curl -I http://vitrine.local` → `301` vers `https://`.

## 10. Site vitrine WordPress

```bash
sudo bash scripts/serveur/10-wordpress.sh
```

WordPress est installé **en ligne de commande** (WP-CLI) : l'assistant web n'est jamais laissé ouvert (piège n°1 du CDC). Les pages Accueil, Formations, Actualités, Contact et deux articles sont créés. Admin : `https://vitrine.local/wp-admin`, identifiant `admin_iuc`, mot de passe : `sudo cat /root/secrets-iuc/wp_admin`.

## 11. Portail étudiant

```bash
sudo bash scripts/serveur/11-portail.sh
```

Le code est dans `sites/portail/` (voir le README du dossier). Comptes de démonstration : `IUC24001` à `IUC24030`, mot de passe `Etudiant2026!` (données **fictives**). Fonctions : connexion, notes et moyenne pondérée, dépôt de PDF, téléchargement, déconnexion.

**Vérifier (F2, F6)** : depuis les 5 postes, `https://vitrine.local` et `https://portail.local` s'ouvrent avec le cadenas. `sudo reboot` puis re-tester : les sites redémarrent seuls.
**Snapshot** : « deux sites en ligne ».

# Phase D — SFTP et noms de domaine (Obato)

## 12. Compte de dépôt SFTP

Copier `~/.ssh/depot-vitrine.pub` dans `cles-publiques/depot-vitrine.pub`, puis sur le serveur :

```bash
sudo bash scripts/serveur/12-sftp.sh
```

**Preuve F7** depuis le PC d'Obato :

```bash
sftp -i ~/.ssh/depot-vitrine depot-vitrine@vitrine.local
sftp> cd public/wp-content/uploads
sftp> put affiche.jpg
ssh -i ~/.ssh/depot-vitrine depot-vitrine@vitrine.local   # → "This service allows sftp connections only."
```

**Noms de domaine (F5)** : fichier hosts déjà en place (étape 2). Vérifier `ping vitrine.local` sur les 5 postes. Dans le dossier, expliquer la chaîne DNS réelle (registrar → enregistrement A → IP publique) et pourquoi on simule avec `hosts`. Si `.local` pose problème sur un Mac (mDNS), passer **tout le monde** en `.test` : modifier `config.env`, relancer les étapes 8, 9, 10 (`wp search-replace`) et le fichier hosts.

# Phase E — Sécurité (Tchinda)

## 13. Fail2ban

```bash
sudo bash scripts/serveur/13-fail2ban.sh
```

Quatre prisons : `sshd`, `portail-auth` (lit le journal écrit par le portail), `wordpress-login`, `recidive`. Le bannissement passe par **nftables**, ce qui bloque aussi les attaquants venant du VPN Tailscale (avec l'action `ufw`, ils passaient à travers : point d'expert à expliquer au jury).

## 14. En-têtes, compression, cache, OPcache

> **Faire d'abord les mesures « AVANT »** (étape 20), puis seulement :

```bash
sudo bash scripts/serveur/14-durcissement-performance.sh
```

Pour mesurer l'effet de chaque optimisation séparément : lancer d'abord avec `--sans-opcache`, mesurer, relancer sans option, mesurer, puis activer WP Super Cache, mesurer.
**Vérifier** : `curl -kI https://vitrine.local` montre `Server: Apache` (sans version), `Strict-Transport-Security`, `X-Frame-Options`, `X-Content-Type-Options`.

# Phase F — Exploitation (Tayouo)

## 15. Disque de sauvegarde

**Snapshot avant** (le formatage efface le disque). Faire vérifier `lsblk` par Pelmbia.

```bash
sudo bash scripts/serveur/15-disque-sauvegarde.sh     # demande de taper OUI-FORMATER
```

Le script refuse de formater le disque système ou un disque déjà monté. **Vérifier** : `df -h /backup` ; `sudo reboot` puis `df -h /backup` (monté automatiquement grâce à l'UUID dans `/etc/fstab`).

## 16. Sauvegardes, restauration, alertes

Préparer les alertes Telegram (gratuit, 5 min) : dans Telegram, parler à **@BotFather** → `/newbot` → copier le *token*. Créer un groupe Telegram du projet, y ajouter le bot, envoyer un message, puis ouvrir `https://api.telegram.org/bot<TOKEN>/getUpdates` pour lire le `chat.id` (négatif pour un groupe). Remplir `TELEGRAM_TOKEN` et `TELEGRAM_CHAT_ID` dans `config.env`.

```bash
sudo bash scripts/serveur/16-sauvegardes-exploitation.sh
```

Le script installe dans `/usr/local/bin` : `sauvegarde.sh`, `restauration.sh`, `alerte.sh`, `verif-sante.sh`, `maj-hebdo.sh`, `demo-reset.sh` ; crée `/etc/cron.d/iuc` (sauvegarde chaque jour à 20 h, contrôle de santé toutes les 5 min) ; lance une première sauvegarde et envoie une alerte de test.

Commandes du quotidien :

```bash
sudo sauvegarde                         # sauvegarde immédiate
sudo restauration --liste               # sauvegardes disponibles
sudo restauration derniere vitrine      # restaurer le site vitrine (fichiers + base), chronométré
sudo restauration 2026-12-20_200000 portail
tail /var/log/sauvegarde.log
```

**Tester la restauration dans ta VM d'entraînement d'abord**, puis sur le serveur, et noter le temps (objectif **RTO 30 min**, **RPO 24 h**). Copie hors site chaque dimanche depuis ton PC : `bash scripts/poste/recuperer-sauvegarde.sh` puis dépôt du `.gpg` (chiffré) sur un stockage en ligne. → règle **3-2-1** respectée.

## 17. Supervision Netdata

```bash
less /tmp/netdata-kickstart.sh            # (après téléchargement par le script)
sudo bash scripts/serveur/17-supervision-netdata.sh
```

Netdata écoute **seulement** sur `127.0.0.1:19999`. Depuis ton PC : `ssh srv` (le raccourci ouvre automatiquement le tunnel) puis `http://localhost:19999`. Les deux sites sont surveillés par `httpcheck`. Le contrôle `verif-sante.sh` reste actif même si Netdata tombe. Limite à écrire : si la VM entière est éteinte, aucune alerte ne part (solution : Uptime Kuma sur une autre machine).

## 18. Mises à jour

```bash
sudo bash scripts/serveur/18-mises-a-jour.sh
```

Politique (F12) : correctifs de sécurité Debian automatiques chaque jour ; mise à jour complète **le samedi** avec `sudo maj-hebdo.sh` (sauvegarde → apt → WordPress → contrôle → redémarrage si demandé) ; migration Debian 13 testée sur un clone de la VM.

# Phase G — Tests, pannes et recette

## 19. Tests de sécurité du portail (Tchinda + Selle)

Depuis un poste : `bash scripts/tests/test-securite-portail.sh portail.local` → 16 contrôles (injection SQL, CSRF, XSS, fichier PHP déguisé, accès aux dossiers sensibles, en-têtes). Copier la sortie dans le rapport de tests.

## 20. Performance avant / après (Tchinda)

Depuis **toujours le même PC** (jamais depuis la VM) :

```bash
bash scripts/tests/test-charge.sh vitrine.local avant          # S5, avant l'étape 14
bash scripts/tests/test-charge.sh vitrine.local apres-opcache  # après chaque optimisation
```

Les résultats s'ajoutent dans `resultats-charge.csv` (3 paliers × 3 essais). Pendant le test, regarder CPU et mémoire dans Netdata. Faire la moyenne des 3 essais et remplir le tableau du rapport.

## 21. Force brute SSH (Tchinda)

Depuis le PC désigné (il sera banni 10 min, garder la console de la VM ouverte) :
`bash scripts/tests/test-fail2ban.sh 100.x.y.z`. Sur le serveur : `sudo bash scripts/pannes/panne.sh 3 diagnostiquer`.

## 22. Scénarios de panne et recette

Avant chaque répétition : snapshot + `sudo sauvegarde demo-ref`. Après : `sudo demo-reset.sh`.

| N° | Panne | Déclencher | Diagnostiquer | Réparer |
|---|---|---|---|---|
| 1 | Service web arrêté | `sudo bash scripts/pannes/panne.sh 1 declencher` | `… 1 diagnostiquer` | `… 1 reparer` |
| 2 | Site supprimé | `… 2 declencher` | `… 2 diagnostiquer` | `… 2 reparer` |
| 3 | Force brute SSH | `test-fail2ban.sh` depuis un PC | `… 3 diagnostiquer` | `… 3 reparer` |
| 4 | Pic de connexions | `test-charge.sh` depuis un PC | `… 4 diagnostiquer` | étape 14 puis nouvelle mesure |
| 5 | Disque saturé | `… 5 declencher` | `… 5 diagnostiquer` | `… 5 reparer` |

Chaque réparation est **chronométrée** et notée dans `/var/log/pannes-demo.log`.

**Recette automatique** : `sudo bash scripts/tests/verifier-recette.sh` contrôle F1 à F12 et enregistre les preuves dans `/root/recette-DATE.txt`. La validation finale est faite par un autre membre que le responsable (colonne « Validé par » du rapport de tests).

# Phase H — Livrables et soutenance

## 23. Documents

Les quatre livrables écrits sont dans `livrables/`, déjà rédigés. Il reste à remplacer chaque **[À COMPLÉTER]** par vos valeurs réelles : versions installées, adresses, mesures, temps de restauration, captures. Ne jamais inventer un chiffre : ce qui est estimé est écrit comme une estimation.

| Livrable | Fichier | Responsable |
|---|---|---|
| Dossier technique | `livrables/1-Dossier_technique.docx` | Obato (assemblage) |
| Guide d'administration | `livrables/2-Guide_administration.docx` | Tayouo |
| Rapport de tests | `livrables/3-Rapport_de_tests.docx` | Tchinda |
| Soutenance | `livrables/4-Soutenance.pptx` | tous (4 min chacun) |

Captures à prendre (sans aucun mot de passe visible) : sites avec cadenas, `apache2ctl -S`, `SHOW GRANTS`, `ufw status`, `ss -tlnp`, `sshd -T`, connexion SFTP, Netdata, alerte Telegram, restauration chronométrée, `fail2ban-client status sshd`, résultats `ab`.

## 24. Soutenance (20 min + 10 min de questions)

* Gel technique le **19 janvier** : plus aucune nouvelle fonction.
* Jour J : la VM tourne **sur le PC présenté**, fichier hosts → `192.168.56.10` (le réseau de la salle peut bloquer Tailscale).
* Plan B : vidéo de chaque démo, OVA exportée, deuxième PC prêt, diapos sur clé USB.
* Deux répétitions complètes chronométrées. Juste avant de passer : `sudo demo-reset.sh`.
