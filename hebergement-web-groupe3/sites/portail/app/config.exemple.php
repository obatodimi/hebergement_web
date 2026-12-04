<?php
// Modèle. Le vrai fichier app/config.local.php est créé par scripts/serveur/11-portail.sh
// avec le mot de passe généré. Il est exclu de Git (.gitignore).
return [
    'db_dsn'       => 'mysql:host=localhost;dbname=portail_db;charset=utf8mb4',
    'db_user'      => 'portail_user',
    'db_pass'      => 'A_REMPLACER',
    'stockage'     => '/var/www/portail/stockage',
    'journal_auth' => '/var/log/portail/auth.log',
];
