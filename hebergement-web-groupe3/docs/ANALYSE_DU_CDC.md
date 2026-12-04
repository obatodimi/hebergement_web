---
title: "Ce qui manquait au cahier des charges v3 — et ce que le kit ajoute"
---

Le CDC v3 est un très bon document d'**organisation** (rôles, planning, méthode, recette). Il lui manquait surtout de quoi **produire** les livrables, et il contenait quelques pièges techniques. Ce document liste précisément les écarts, pour que le groupe sache ce qui a changé.

# 1. Ce qui manquait

| Manque dans le CDC | Ce que le kit fournit |
|---|---|
| Aucun script complet : des extraits de commandes à recopier à la main | 19 scripts serveur numérotés, relançables, commentés, avec copies `.bak`, contrôles et journal des changements |
| Aucun code du portail étudiant (seulement 6 lignes de connexion) | Portail PHP complet testé : connexion, notes + moyenne pondérée, dépôt PDF, téléchargement, déconnexion, CSRF, limitation des tentatives, schéma SQL et 30 étudiants fictifs |
| Aucun diagramme (seulement un schéma ASCII) | 14 diagrammes (PNG + SVG + sources Mermaid modifiables) |
| Livrables non rédigés (seulement un plan) | Dossier technique, guide d'administration, rapport de tests (.docx) et diapositives (.pptx) rédigés, avec cases [À COMPLÉTER] pour les mesures réelles |
| Restauration « tout ou rien » (une seule archive pour les deux bases) | Une archive par base et par site : on peut restaurer la vitrine sans toucher au portail |
| Pas de copie hors site concrète | Export chiffré AES-256 récupéré par le PC d'un membre (le serveur n'a aucun accès aux PC) |
| Alerte reçue = dépend entièrement de la configuration de Netdata | Contrôle indépendant `verif-sante.sh` toutes les 5 min + alertes Telegram au changement d'état |
| Script de « mode démo » seulement évoqué | `demo-reset.sh` + sauvegarde nommée `demo-ref` |
| Scénarios de panne décrits mais pas outillés | `panne.sh N declencher/diagnostiquer/reparer` avec chronomètre |
| Recette manuelle | `verifier-recette.sh` : contrôle automatique F1-F12 et fichier de preuves daté |
| Tests d'injection décrits en une phrase | `test-securite-portail.sh` : 16 contrôles automatiques |
| Test de charge sans format de résultats | `test-charge.sh` : 3 paliers × 3 essais → CSV prêt pour le rapport |
| Configuration des postes manuelle | scripts hosts + `ssh srv` (+ tunnel Netdata automatique) pour Linux, macOS, Windows |
| Pas de protection force brute pour WordPress ni pour le portail | prisons Fail2ban `wordpress-login`, `portail-auth`, `recidive` |

# 2. Pièges techniques corrigés

| Point du CDC | Problème | Correction |
|---|---|---|
| Fail2ban avec l'action par défaut + Tailscale | Tailscale accepte tout le trafic de `tailscale0` avant UFW : un attaquant venant du VPN n'est **pas** bloqué, la démo « force brute » échoue | `banaction = nftables-multiport` (table prioritaire) |
| Installation de WordPress par l'assistant web | Fenêtre où n'importe qui peut finir l'installation (le CDC le cite lui-même comme piège) | Installation complète en ligne de commande (WP-CLI) |
| `wp-config.php` laissé en 644 et compte SFTP dans le groupe www-data | Le compte SFTP pouvait lire le mot de passe de la base | `wp-config.php` en 600 |
| PHP exécutable dans `wp-content/uploads` (zone SFTP) | Un fichier `.php` déposé deviendrait exécutable | Exécution PHP interdite dans `uploads` |
| Sauvegarde sans verrou ni contrôle d'espace | Deux sauvegardes simultanées ou disque plein = archive corrompue | `flock`, contrôle d'espace, alerte en cas d'échec |
| Sauvegarde à 2 h du matin | Le PC hôte est éteint la nuit (le CDC le signale) | 20 h par défaut, réglable dans `config.env` |
| Aucune rotation des journaux du projet | Disque qui se remplit | `/etc/logrotate.d/iuc` |
| Vérification HTTPS de Netdata avec certificat de test | Échec de la vérification TLS | L'autorité mkcert est ajoutée au magasin du serveur |
| Apache avertit « Could not reliably determine the server's FQDN » | Bruit dans les journaux | `ServerName srv-iuc` global |
| `.local` | Conflit possible avec mDNS (macOS) | Un seul paramètre à changer dans `config.env` pour passer en `.test` |

# 3. Ce qui reste à faire par le groupe

Le kit ne peut pas remplacer : l'installation réelle de la VM, les mesures (performance, temps de restauration), les captures, les montants des coûts avec leurs sources, la justification des notes du tableau de critères en réunion, les répétitions de la soutenance, et surtout **la compréhension de chaque commande** par celui qui la présente.
