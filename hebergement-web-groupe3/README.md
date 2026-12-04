# Kit complet — Projet « Gestion et hébergement web » · Groupe 3 · IUC

Tout ce qu'il faut pour réaliser le projet du début à la fin : étapes, scripts, configurations, code du portail, diagrammes et livrables.

## Par où commencer

1. **Lire `docs/GUIDE_PAS_A_PAS.docx`** (ou `.md`) : toutes les étapes dans l'ordre, qui fait quoi, les commandes, comment vérifier.
2. Lire `docs/ANALYSE_DU_CDC.md` : ce qui manquait au cahier des charges v3 et ce qui a été corrigé.
3. Pousser ce dossier dans le dépôt GitHub privé du groupe (le `.gitignore` protège les secrets).
4. Sur le serveur : `cp config.env.exemple config.env`, l'adapter, puis lancer les scripts `scripts/serveur/00` à `18` dans l'ordre.

## Contenu

| Dossier | Contenu |
|---|---|
| `docs/` | Guide pas à pas, analyse du CDC, captures du portail, modèles (fiche, compte rendu) |
| `livrables/` | **1-Dossier_technique.docx · 2-Guide_administration.docx · 3-Rapport_de_tests.docx · 4-Soutenance.pptx** (sources Markdown dans `livrables/src/`) |
| `diagrammes/` | 14 diagrammes en PNG et SVG + sources Mermaid modifiables (`sources/*.mmd`) |
| `scripts/serveur/` | Étapes 00 à 18 : système, réseau, comptes, SSH, pare-feu, LAMP, bases, HTTPS, vhosts, WordPress, portail, SFTP, Fail2ban, durcissement, disque, sauvegardes, Netdata, mises à jour |
| `scripts/exploitation/` | Installés dans `/usr/local/bin` : sauvegarde, restauration, alerte, verif-sante, maj-hebdo, demo-reset |
| `scripts/tests/` | Recette F1-F12 automatique, tests de sécurité du portail, test de charge, test Fail2ban |
| `scripts/pannes/` | Les 5 scénarios de panne (déclencher / diagnostiquer / réparer, chronométrés) |
| `scripts/poste/` | Inventaire, configuration hosts + `ssh srv` (Linux, macOS, Windows), récupération de la copie hors site |
| `configs/` | Tous les fichiers de configuration (Apache, SSH, Fail2ban, PHP, MariaDB, apt) |
| `sites/portail/` | Code complet du portail étudiant (PHP) + schéma SQL + données fictives |
| `cles-publiques/` | Y déposer les `.pub` des membres (jamais les clés privées) |

## Ordre des scripts serveur et responsables

| Script | Rôle | Resp. |
|---|---|---|
| 00-verifier-prerequis | contrôle sans rien modifier | Pelmbia |
| 01-systeme-base · 02-reseau · 03-comptes-ssh · 04-ssh-durcissement · 05-pare-feu | système, réseau, accès | Pelmbia |
| 06-pile-web · 07-bases-de-donnees · 08-https-certificats · 09-vhosts · 10-wordpress · 11-portail | pile web et sites | Selle |
| 12-sftp | SFTP chrooté | Obato |
| 13-fail2ban · 14-durcissement-performance | sécurité, performance | Tchinda |
| 15-disque-sauvegarde · 16-sauvegardes-exploitation · 17-supervision-netdata · 18-mises-a-jour | exploitation | Tayouo |

## Ce qui a été vérifié

* Tous les scripts : syntaxe bash + ShellCheck.
* Portail : testé sous Apache 2.4 + PHP + MariaDB avec les vhosts et le durcissement du kit (16/16 contrôles de sécurité réussis, dépôt et téléchargement de PDF, limitation des tentatives, déconnexion).
* Configurations Apache (`configtest`), SSH (`sshd -t`), Fail2ban (`fail2ban-client -t`, `fail2ban-regex` sur les filtres personnalisés).
* Non testable hors de votre VM : Tailscale, Netdata, mkcert, WP-CLI, formatage du disque — suivre le guide et vérifier à chaque étape.

> Chacun doit comprendre ce qu'il exécute et présente, y compris ce qui vient de ce kit (section 14.2 du CDC).
