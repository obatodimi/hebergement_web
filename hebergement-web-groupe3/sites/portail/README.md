# Portail étudiant (PHP 8.2, sans framework)

```
portail/
├── public/            ← seul dossier servi par Apache (DocumentRoot)
│   ├── index.php        connexion (CSRF, limitation 5 échecs / 15 min, journal Fail2ban)
│   ├── notes.php        notes par semestre + moyenne pondérée
│   ├── depot.php        dépôt de PDF (extension + type réel + signature, 2 Mo, nom aléatoire)
│   ├── telecharger.php  téléchargement (contrôle du propriétaire)
│   ├── deconnexion.php  POST + CSRF
│   └── assets/style.css
├── app/
│   ├── bootstrap.php    session, PDO, CSRF, échappement, limitation, gabarit
│   └── config.exemple.php  (config.local.php est généré sur le serveur, hors Git)
└── sql/
    ├── schema.sql            5 tables (etudiants, matieres, notes, documents, tentatives_connexion)
    └── donnees-fictives.php  30 étudiants fictifs, 6 matières, 2 semestres
```

Déploiement : `sudo bash scripts/serveur/11-portail.sh` (crée `config.local.php`, droits, données).
Comptes de démo : IUC24001 … IUC24030 / `Etudiant2026!`.

Essai local sans serveur (PHP + MariaDB sur ton PC) :
```bash
sudo mariadb -e "CREATE DATABASE portail_db; CREATE USER portail_user@localhost IDENTIFIED BY 'test'; GRANT SELECT,INSERT,UPDATE,DELETE ON portail_db.* TO portail_user@localhost;"
sudo mariadb portail_db < sql/schema.sql && php sql/donnees-fictives.php | sudo mariadb portail_db
mkdir -p /tmp/stock /tmp/plog
cd public && PORTAIL_PASS=test PORTAIL_STOCKAGE=/tmp/stock PORTAIL_JOURNAL=/tmp/plog/auth.log php -S 127.0.0.1:8080
```
