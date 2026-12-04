---
title: "Dossier technique"
subtitle: "Mise en place, hébergement et administration de l'infrastructure web d'un établissement scolaire"
author: "Groupe 3 — OBATO ELOMBA Yann Dimitri · PELMBIA Christian Echos · SELLE MATOMO Danielle Lynn · TAYOUO TALA Yan Coling · TCHINDA MEITANG Junior"
date: "IUC Douala · Licence 3 Informatique · Janvier 2027"
---

> **Mode d'emploi pour le groupe (à supprimer avant le rendu)** : ce dossier est rédigé à partir des choix du cahier des charges v3 et des scripts du kit. Remplacer chaque **[À COMPLÉTER]** par la valeur réelle relevée sur votre serveur (versions, adresses, mesures, montants avec leur source). Aucune mesure ne doit être inventée.

# 1. Introduction *(Obato)*

## 1.1 Contexte

Un établissement d'enseignement supérieur d'environ 1 500 étudiants et 60 enseignants héberge son site vitrine chez un prestataire externe, pour un coût annuel élevé. Ce site est lent aux heures de pointe, indisponible pendant les inscriptions et la publication des résultats, et ne dispose d'aucune sauvegarde fiable. L'administration souhaite aussi proposer des services en ligne : portail d'inscription, consultation des notes, dépôt de documents et messagerie. Le service informatique n'a ni budget pour un hébergement haut de gamme, ni procédure d'administration écrite.

## 1.2 Problématique

**Comment concevoir, héberger et administrer une infrastructure web fiable, sécurisée et économique pour un établissement scolaire, en choisissant le type de serveur le mieux adapté à ses besoins et à ses ressources ?**

## 1.3 Besoins identifiés

| Code | Besoin | Traduction technique |
|---|---|---|
| B1 | Site vitrine rapide et toujours disponible | WordPress sur Apache, cache, compression, OPcache, supervision |
| B2 | Portail étudiant (notes, documents) | Application PHP sécurisée, base dédiée, HTTPS |
| B3 | Ne plus perdre de données | Sauvegarde quotidienne automatique, règle 3-2-1, restauration testée |
| B4 | Sécurité des données des étudiants | HTTPS, pare-feu, SSH par clés, Fail2ban, moindre privilège, loi n° 2024/017 |
| B5 | Coût maîtrisé | Logiciels libres, serveur choisi selon un tableau de critères |
| B6 | Administration possible par le service informatique | Guide d'administration, scripts commentés, fiches réflexes |
| B7 | Réagir aux incidents | Alertes, procédures de dépannage, scénarios de panne répétés |

## 1.4 Périmètre

Obligatoire : exigences F1 à F13 (voir le rapport de tests). Hors périmètre : le serveur de messagerie institutionnelle, étudié en section 2.8 et présenté en perspective, car sa sécurisation (SPF, DKIM, DMARC, réputation de l'adresse IP, anti-spam) dépasse le temps du projet.

# 2. Étude des types d'hébergement et des rôles de serveur

## 2.1 Hébergement mutualisé *(Obato)*

**Principe** : plusieurs centaines de sites partagent le même serveur physique et le même logiciel serveur ; le client dispose d'un espace disque, d'une base de données et d'un panneau de gestion (cPanel, Plesk).
**Avantages** : très économique, aucune administration système, sauvegardes souvent incluses.
**Limites** : ressources partagées (un site voisin chargé ralentit le nôtre), pas d'accès root, choix des versions imposé, aucune maîtrise de la sécurité du serveur. **C'est vraisemblablement la situation actuelle de l'établissement**, ce qui explique la lenteur aux heures de pointe.

## 2.2 Serveur privé virtuel (VPS) *(Pelmbia)*

**Principe** : un serveur physique est découpé par un hyperviseur (KVM, VMware) en machines virtuelles isolées ; chaque client reçoit une VM avec ses propres ressources garanties et un accès root.
**Avantages** : bon compromis coût/contrôle, ressources réservées, système au choix, adresse IP publique, montée en gamme en quelques minutes.
**Limites** : toute l'administration (mises à jour, sécurité, sauvegardes) est à la charge du client ; paiement le plus souvent par carte bancaire internationale.

## 2.3 Serveur dédié *(Pelmbia)*

**Principe** : une machine physique entière louée chez un hébergeur ou achetée.
**Avantages** : performances maximales et constantes, maîtrise totale du matériel.
**Limites** : coût élevé, maintenance matérielle, surdimensionné pour 1 500 étudiants.

## 2.4 Cloud IaaS / PaaS *(Tchinda)*

**Principe** : ressources à la demande facturées à l'usage. IaaS : on loue des VM, du stockage et du réseau (AWS EC2, Azure, GCP). PaaS : on dépose son application, le fournisseur gère le système (Heroku, App Engine).
**Avantages** : évolutivité automatique (absorber le pic du jour des résultats), haute disponibilité multi-zones.
**Limites** : coût variable difficile à prévoir, dépendance au fournisseur, données hébergées à l'étranger (point à vérifier au regard de la loi n° 2024/017).

## 2.5 Auto-hébergement sur site (on-premise) *(Tayouo)*

**Principe** : le serveur est installé dans les locaux de l'établissement et administré par son service informatique.
**Avantages** : données maîtrisées sur place, pas d'abonnement, matériel réutilisable.
**Limites** : dépend de l'électricité (coupures ENEO → onduleur indispensable), d'une connexion Internet avec IP publique fixe et d'une salle sécurisée ; compétences internes nécessaires.

## 2.6 Conteneurs (Docker) *(Tchinda)*

**Principe** : chaque application est empaquetée avec ses dépendances dans un conteneur isolé qui partage le noyau de l'hôte.
**Avantages** : déploiement rapide et reproductible, versions figées, migration facile d'un serveur à l'autre.
**Limites** : courbe d'apprentissage, persistance des données et sécurité des images à gérer. **Les conteneurs ne sont pas un type d'hébergement concurrent** : c'est une technique de déploiement qui s'ajoute à n'importe lequel des hébergements précédents (un VPS peut exécuter Docker).

## 2.7 Rôles de serveur *(Selle, Obato, Tchinda)*

| Rôle | Fonction | Logiciels | Dans notre projet |
|---|---|---|---|
| Serveur web | Répond aux requêtes HTTP/HTTPS et sert les pages | Apache, Nginx, IIS, LiteSpeed | Apache 2.4 |
| Serveur d'applications | Exécute le code dynamique | PHP-FPM, mod_php, Tomcat, Node.js, Gunicorn | mod_php (PHP 8.2) |
| Base de données | Stocke et interroge les données | MySQL/MariaDB, PostgreSQL | MariaDB 10.11 |
| DNS | Traduit un nom en adresse IP | BIND, dnsmasq, Unbound | simulé par le fichier hosts |
| Messagerie | Envoie et reçoit le courrier | Postfix, Dovecot, Exchange | perspective (§ 2.8) |
| FTP / SFTP | Transfert de fichiers | vsftpd, OpenSSH (SFTP) | SFTP OpenSSH chrooté |
| Proxy inverse | Reçoit les requêtes à la place des serveurs, termine le TLS, met en cache | Nginx, HAProxy, Traefik | perspective |
| Équilibrage de charge | Répartit les requêtes entre plusieurs serveurs | HAProxy, Nginx, LVS | perspective |

**Apache ou Nginx ?** Apache traite les requêtes avec des processus ou des threads (modules MPM) et accepte la configuration décentralisée par `.htaccess`, nécessaire aux permaliens de WordPress. Nginx utilise une boucle d'événements asynchrone : il consomme moins de mémoire sous forte concurrence et excelle pour les fichiers statiques et le rôle de proxy inverse, mais n'exécute pas PHP lui-même (il passe par PHP-FPM) et ignore `.htaccess`. Nous retenons Apache pour sa simplicité avec WordPress et les compétences du groupe ; Nginx placé devant Apache en proxy inverse est la première évolution proposée si la charge augmente.

**FTP ou SFTP ?** FTP transmet identifiants et fichiers en clair et ouvre des ports de données supplémentaires. SFTP passe dans le tunnel chiffré SSH, sur le seul port 22 déjà ouvert. Nous utilisons SFTP.

## 2.8 Messagerie institutionnelle (perspective) *(Tayouo)*

Un serveur de messagerie demande Postfix (envoi), Dovecot (boîtes), un anti-spam, des enregistrements DNS MX, SPF, DKIM et DMARC, une adresse IP publique propre (non listée comme spam) et une surveillance constante. Une erreur rend l'établissement incapable d'écrire à ses étudiants. **Recommandation** : utiliser une offre de messagerie hébergée pour l'éducation et réserver l'auto-hébergement au web.

# 3. Choix du type de serveur *(Obato, avec tout le groupe)*

## 3.1 Tableau de critères

Notes de 1 (mauvais) à 5 (excellent) proposées par le groupe ; total = somme des (note × poids).

| Critère | Poids | Mutualisé | VPS | Dédié | Cloud | Sur site | Conteneurs* |
|---|---|---|---|---|---|---|---|
| Coût | 30 % | 5 | 4 | 1 | 2 | 3 | 4 |
| Performance | 20 % | 2 | 4 | 5 | 5 | 3 | 4 |
| Sécurité et maîtrise | 20 % | 1 | 4 | 5 | 3 | 5 | 4 |
| Compétences de l'équipe | 20 % | 5 | 4 | 2 | 2 | 4 | 2 |
| Évolutivité | 10 % | 1 | 4 | 2 | 5 | 2 | 4 |
| **Total sur 5** | | **3,2** | **4,0** | **2,9** | **3,1** | **3,5** | **3,6** |

\* Technique de déploiement combinable avec les autres (§ 2.6), notée à titre indicatif.

**Justification des notes** [À COMPLÉTER : une phrase par note, validée en réunion]. Exemples : Mutualisé / Sécurité 1 = aucun accès root, impossible d'installer Fail2ban ou de régler le pare-feu. VPS / Coût 4 = quelques milliers de FCFA par mois [À COMPLÉTER : prix relevé, fournisseur, date]. Dédié / Compétences 2 = maintenance matérielle hors de nos compétences. Cloud / Coût 2 = facturation à l'usage imprévisible lors des pics.

![Positionnement qualitatif des types d'hébergement](../../diagrammes/images/14-positionnement-hebergements.png){width=60%}

## 3.2 Décision

1. **Recommandation à l'établissement : un VPS** (meilleur total) hébergeant Apache, MariaDB et PHP, avec sauvegarde hors site chez un autre fournisseur. Évolution : sur site si l'établissement dispose d'une IP publique fixe et d'un onduleur ; cloud si le trafic augmente fortement.
2. **Maquette du projet : une machine virtuelle Debian 12** sur le PC d'un membre, accessible par VPN. Elle reproduit fidèlement un VPS (système, réseau, sécurité, administration identiques) sans carte bancaire. Le passage sur un vrai VPS consiste à rejouer les mêmes scripts, avec Let's Encrypt à la place du certificat de test.

## 3.3 Choix du système d'exploitation

| Critère | Debian 12 | Debian 13 | Ubuntu Server 24.04 | Rocky Linux 9 | Windows Server |
|---|---|---|---|---|---|
| Coût | gratuit | gratuit | gratuit | gratuit | licence payante |
| Stabilité | très élevée | élevée (récente) | élevée | élevée | élevée |
| Support | LTS jusqu'au 30/06/2028 | ~2030 (LTS) | 2029 | 2032 | selon licence |
| Connu du groupe | oui | non | partiel | non | partiel |

**Choix : Debian 12 « Bookworm »**, déjà utilisée dans le groupe et maintenue en LTS jusqu'au 30 juin 2028. Debian 13 est la version stable actuelle : la migration est prévue et sera testée sur un clone de la VM (§ 8.3). Versions réellement installées : [À COMPLÉTER : `cat /etc/debian_version`, `apache2 -v`, `mariadb --version`, `php -v`, `wp core version`].

## 3.4 Estimation des coûts annuels *(Obato)*

Consommation électrique mensuelle (kWh) = puissance (W) × 24 × 30 / 1000, multipliée par le tarif relevé sur une facture ENEO.

| Poste de coût annuel | Solution actuelle (prestataire) | Recommandation (VPS) | Sur site | Source |
|---|---|---|---|---|
| Hébergement ou matériel amorti sur 4 ans | [À COMPLÉTER] | [À COMPLÉTER] | [À COMPLÉTER] | devis / site fournisseur |
| Électricité et onduleur | inclus | inclus | [À COMPLÉTER] | facture ENEO |
| Connexion avec IP publique | inclus | inclus | [À COMPLÉTER] | devis FAI |
| Nom de domaine | [À COMPLÉTER] | [À COMPLÉTER] | [À COMPLÉTER] | registrar |
| Temps d'administration (h/mois × coût) | 0 | [À COMPLÉTER] | [À COMPLÉTER] | estimation |
| **Total** | | | | |

Les montants estimés sont présentés comme tels.

## 3.5 Dimensionnement

Hypothèse : le jour des résultats, 10 % des 1 500 étudiants se connectent en même temps, soit **150 utilisateurs simultanés**. Cette capacité n'est pas affirmée : elle est **mesurée** par le test de charge à 150 connexions simultanées (rapport de tests, § 3). Résultat : [À COMPLÉTER : requêtes/s et temps moyen avec 150 connexions, après optimisation, sur une VM de X Go].

# 4. Architecture

![Architecture globale](../../diagrammes/images/01-architecture-globale.png)

![Réseau, interfaces et flux autorisés](../../diagrammes/images/02-reseau-flux-ports.png)

| Élément | Valeur |
|---|---|
| Nom d'hôte | srv-iuc |
| Système | Debian 12 [À COMPLÉTER : 12.x] |
| Ressources de la VM | 2 vCPU, [À COMPLÉTER] Go RAM, disque 1 : 25 Go, disque 2 : 15 Go |
| Carte 1 | NAT (DHCP), accès Internet sortant |
| Carte 2 | réseau privé hôte, IP fixe 192.168.56.10/24 |
| VPN | Tailscale, adresse [À COMPLÉTER : 100.x.y.z] |
| Ports ouverts | 22/tcp (SSH, SFTP), 80/tcp (redirection), 443/tcp (HTTPS) |
| Services locaux uniquement | MariaDB 127.0.0.1:3306, Netdata 127.0.0.1:19999 |
| Sites | vitrine.local (WordPress), portail.local (PHP) |

![Accès selon les situations](../../diagrammes/images/03-acces-distants.png){width=90%}

**Pourquoi pas le mode pont avec IP fixe ?** L'adresse change dès que le PC hôte change de réseau (maison, école). La carte NAT donne Internet partout, la carte privée donne une adresse fixe locale et Tailscale donne une adresse stable aux autres membres.

# 5. Système, réseau et accès *(Pelmbia)*

## 5.1 Installation

Installation Debian 12 netinst en mode texte, sans environnement de bureau (moins de paquets = moins de failles et de mémoire), avec uniquement « serveur SSH » et « utilitaires usuels ». Procédure détaillée : guide pas à pas, étape 1 ; script `01-systeme-base.sh` (nom d'hôte, fuseau Africa/Douala, synchronisation NTP indispensable aux journaux et certificats).

## 5.2 Réseau

Fichier `/etc/network/interfaces`, ajouté par `02-reseau.sh` :

```
allow-hotplug enp0s8
iface enp0s8 inet static
    address 192.168.56.10/24
```

## 5.3 Comptes et accès SSH

Un compte par membre (jamais de compte partagé), membres des groupes `sudo` et `sshusers`, authentification **par clé ed25519 uniquement**. Fichier `/etc/ssh/sshd_config.d/10-securite.conf` :

```
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
MaxAuthTries 3
AllowGroups sshusers sftpweb
LogLevel VERBOSE
```

La procédure impose de tester la clé des cinq membres **avant** de couper les mots de passe, avec une session ouverte et la console de la VM en secours.

## 5.4 Pare-feu

UFW : tout refuser en entrée sauf 22, 80 et 443 ; tout autoriser en sortie. **Point d'expert** : Tailscale ajoute ses propres règles et accepte le trafic de l'interface `tailscale0` avant UFW. Nous en tirons trois mesures : les services internes écoutent sur 127.0.0.1 seulement (vérifié avec `ss -tlnp`), Fail2ban bannit via **nftables** (table prioritaire sur les règles de Tailscale), et les ACL de la console Tailscale peuvent restreindre les ports accessibles.

## 5.5 Moindre privilège

![Arborescence et droits](../../diagrammes/images/13-arborescence-droits.png){width=85%}

| Compte | Rôle | Shell | sudo |
|---|---|---|---|
| obato, pelmbia, selle, tayouo, tchinda | administrateurs | bash | oui (journalisé) |
| www-data | exécute Apache/PHP | nologin | non |
| depot-vitrine | dépôt SFTP, enfermé dans /var/www/vitrine | nologin | non |
| vitrine_user (MariaDB) | tous droits sur vitrine_db seulement | — | — |
| portail_user (MariaDB) | SELECT, INSERT, UPDATE, DELETE sur portail_db | — | — |

Le code du portail appartient à root (www-data peut le lire mais pas le modifier : une faille PHP ne permet pas de réécrire le site). Les secrets générés sont dans `/root/secrets-iuc` (700).

# 6. Pile web, sites et HTTPS *(Selle)*

## 6.1 Pile LAMP

Apache 2.4, MariaDB 10.11, PHP 8.2 avec mod_php et OPcache. MariaDB est sécurisé (comptes anonymes et base de test supprimés, root en local par socket uniquement) et n'écoute que sur 127.0.0.1.

## 6.2 Hôtes virtuels

Chaque site a son VirtualHost sur le port 80 (redirection permanente 301 vers HTTPS) et sur le port 443 (TLS), son DocumentRoot limité au dossier `public/`, ses journaux séparés. Extrait du site vitrine :

```
<VirtualHost *:443>
    ServerName vitrine.local
    DocumentRoot /var/www/vitrine/public
    SSLEngine on
    SSLCertificateFile    /etc/ssl/certs/iuc.pem
    SSLCertificateKeyFile /etc/ssl/private/iuc.key
    <Directory /var/www/vitrine/public>
        Options -Indexes +FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
    <Directory /var/www/vitrine/public/wp-content/uploads>
        <FilesMatch "\.(php|phtml|phar)$">
            Require all denied
        </FilesMatch>
    </Directory>
</VirtualHost>
```

Le portail ajoute une politique de sécurité du contenu (CSP), des limites d'envoi (2 Mo) et `open_basedir` qui interdit au PHP du portail de lire hors de son dossier.

## 6.3 HTTPS

Environnement de test : certificat signé par une autorité locale créée avec **mkcert**, valable pour `vitrine.local`, `portail.local` et `192.168.56.10`. L'autorité publique (`rootCA.pem`) est installée sur les postes : cadenas sans avertissement. La clé de l'autorité ne quitte jamais le serveur. **En production** : un nom de domaine public et un certificat Let's Encrypt gratuit, renouvelé automatiquement : `certbot --apache -d www.exemple.cm`. Un certificat auto-signé ou local est acceptable pour une maquette car les noms `.local` ne peuvent pas obtenir de certificat public.

## 6.4 Site vitrine WordPress

Installé et configuré en ligne de commande avec WP-CLI : l'assistant web n'est jamais exposé. Pages Accueil, Formations, Actualités, Contact ; éditeur de fichiers désactivé (`DISALLOW_FILE_EDIT`), mises à jour mineures automatiques, `wp-config.php` en 600, PHP interdit dans `uploads`, `xmlrpc.php` bloqué.

## 6.5 Portail étudiant

Application PHP sans framework, développée pour le projet (code dans `sites/portail`).

![Cas d'utilisation](../../diagrammes/images/05-cas-utilisation.png){width=60%}

![Modèle de données du portail](../../diagrammes/images/06-mcd-portail.png){width=90%}

![Séquence de connexion sécurisée](../../diagrammes/images/04-sequence-connexion-portail.png)

| Menace | Protection mise en place |
|---|---|
| Injection SQL | requêtes préparées PDO partout, émulation désactivée |
| XSS | `htmlspecialchars` sur toute donnée affichée, CSP `default-src 'self'` |
| CSRF | jeton aléatoire de 256 bits vérifié par `hash_equals` sur chaque POST, cookie SameSite=Strict |
| Vol de session | cookie Secure + HttpOnly, `session_regenerate_id` à la connexion, expiration 30 min |
| Mots de passe | `password_hash` (bcrypt), jamais en clair, re-hachage automatique |
| Force brute | 5 échecs / 15 min par IP (HTTP 429) + journal lu par Fail2ban (ban 15 min) |
| Fichier malveillant | extension .pdf + type MIME réel + signature `%PDF-`, 2 Mo max, nom aléatoire, stockage hors du dossier web, 20 fichiers max |
| Accès aux documents d'autrui | contrôle du propriétaire à chaque téléchargement |

![Captures du portail (environnement de test, données fictives)](../../docs/captures/portail-notes.png){width=70%}

**Pourquoi PHP simple plutôt que Laravel ?** Debian 12 fournit PHP 8.2 ; Laravel 13 exige PHP 8.3 et les correctifs de sécurité de Laravel 12 s'arrêtent le 24 février 2027. Une application courte, entièrement comprise par l'équipe, est plus facile à justifier et à maintenir.

# 7. SFTP et noms de domaine *(Obato)*

## 7.1 SFTP

Le compte `depot-vitrine` (groupe `sftpweb`) n'a pas de shell et est enfermé (chroot) dans `/var/www/vitrine` ; il ne peut écrire que dans `wp-content/uploads`. Sa clé est rangée dans `/etc/ssh/cles/` (il ne peut pas la modifier). Configuration `/etc/ssh/sshd_config.d/20-sftp.conf` :

```
Match Group sftpweb
    AuthorizedKeysFile /etc/ssh/cles/%u
    ChrootDirectory %h
    ForceCommand internal-sftp -u 0002 -l INFO
    AllowTcpForwarding no
    X11Forwarding no
Match all
```

## 7.2 Noms de domaine

En production, l'établissement achète un domaine (par exemple en `.cm`) auprès d'un registrar et crée des enregistrements DNS `A` (ou `AAAA`) : `www` et `portail` → adresse IP publique du serveur. Dans la maquette, sans domaine public, la résolution est simulée par le fichier hosts de chaque poste (adresse Tailscale à distance, 192.168.56.10 le jour de la soutenance). dnsmasq a été essayé en VM ; il n'est pas activé sur le serveur car il ouvrirait le port 53. En cas de conflit avec mDNS sur macOS, le suffixe `.test` (réservé par la RFC 2606) remplace `.local`.

# 8. Administration *(Tayouo)* — résumé, détails dans le guide d'administration

## 8.1 Sauvegarde et restauration

![Stratégie de sauvegarde 3-2-1](../../diagrammes/images/07-sauvegarde-3-2-1.png){width=60%}

Sauvegarde quotidienne à 20 h (heure où le PC hôte est allumé) : une archive par base (`mysqldump --single-transaction`, sans bloquer le site), une par site, une pour les configurations, empreintes SHA-256, rotation 7 jours. Export chiffré AES-256 récupéré chaque dimanche par le PC d'un autre membre puis déposé en ligne : **3 copies, 2 supports, 1 hors site**. Objectifs : **RPO 24 h**, **RTO 30 min**. Restauration mesurée : [À COMPLÉTER : durée réelle]. Un snapshot de VM sur le même PC n'est pas une sauvegarde : il disparaît avec le PC.

## 8.2 Supervision et alertes

Netdata (CPU, mémoire, disques, réseau, Apache, MariaDB, disponibilité HTTPS des deux sites), accessible seulement par tunnel SSH. Contrôle indépendant `verif-sante.sh` toutes les 5 minutes (sites, services, disques, âge de la dernière sauvegarde), alerte Telegram au changement d'état. Limite : si la VM est éteinte, aucune alerte n'est envoyée (correctif proposé : Uptime Kuma sur une autre machine).

## 8.3 Mises à jour

Correctifs de sécurité automatiques chaque jour (unattended-upgrades) ; mise à jour complète chaque samedi après sauvegarde (`maj-hebdo.sh`) ; WordPress, thèmes et extensions chaque semaine ; redémarrage décidé par l'administrateur ; migration vers Debian 13 testée sur un clone.

## 8.4 Journaux

Journaux d'accès et d'erreurs séparés par site, rotation hebdomadaire (logrotate), analyse des comportements anormaux (`awk '{print $1}' access.log | sort | uniq -c | sort -rn | head`), journal SSH dans journald, journal d'authentification du portail.

# 9. Sécurité et performance *(Tchinda)* — résumé, détails dans le rapport de tests

| Domaine | Mesures |
|---|---|
| Fail2ban | prisons sshd (4 essais/10 min), portail-auth, wordpress-login, recidive (1 semaine) ; action nftables |
| En-têtes | HSTS, X-Frame-Options, X-Content-Type-Options, Referrer-Policy, Permissions-Policy, CSP (portail) ; version d'Apache masquée |
| Durcissement | TRACE désactivé, fichiers cachés interdits, PHP : `expose_php` et `display_errors` désactivés, cookies sécurisés |
| Performance | compression (deflate), cache navigateur (expires), OPcache, cache de pages WordPress, réglage MariaDB |

Résultats chiffrés avant/après : [À COMPLÉTER depuis le rapport de tests].

# 10. Données personnelles

Seules des données fictives sont utilisées. Le Cameroun dispose de la loi n° 2024/017 du 23 décembre 2024 relative à la protection des données à caractère personnel ; une mise en production réelle devrait être validée avec l'administration ou un juriste (finalité, durée de conservation, sécurité, information des étudiants, localisation de l'hébergement).

# 11. Limites et perspectives *(Obato, relu par tous)*

| Limite | Perspective |
|---|---|
| Un seul serveur = point de panne unique | second serveur, réplication MariaDB, proxy inverse + équilibrage de charge |
| Dépend du PC hôte et du courant | VPS en production, onduleur si sur site |
| Pas d'alerte si la VM est éteinte | Uptime Kuma sur une autre machine |
| Certificat de test | domaine public + Let's Encrypt |
| Messagerie non traitée | offre hébergée pour l'éducation |
| Passage à 5 000 utilisateurs | Nginx en proxy/cache devant Apache, PHP-FPM, Redis, plusieurs serveurs web derrière HAProxy |
| Déploiement manuel | conteneurs Docker et intégration continue |

# 12. Conclusion

[À COMPLÉTER — 10 lignes : rappel de la problématique, choix effectué et sa justification, ce qui fonctionne (deux sites HTTPS, sécurité, supervision, sauvegarde restaurée en X min, N pannes démontrées), ce que le groupe a appris, recommandation finale à l'établissement.]

# Annexes

* A. Procédures détaillées : `docs/GUIDE_PAS_A_PAS` et scripts commentés du dépôt.
* B. Fichiers de configuration : dossier `configs/` du dépôt.
* C. Rapport de tests et guide d'administration (documents séparés).
* D. Sources : énoncé du projet ; https://www.debian.org/releases/bookworm/ ; https://httpd.apache.org/docs/2.4/ ; https://mariadb.com/kb/ ; https://www.php.net/manual/fr/ ; https://developer.wordpress.org/cli/commands/ ; https://github.com/fail2ban/fail2ban ; https://learn.netdata.cloud/ ; https://tailscale.com/kb ; https://github.com/FiloSottile/mkcert ; https://letsencrypt.org/fr/docs/ ; OWASP Top 10 (https://owasp.org/Top10/) ; loi n° 2024/017 du 23 décembre 2024.
