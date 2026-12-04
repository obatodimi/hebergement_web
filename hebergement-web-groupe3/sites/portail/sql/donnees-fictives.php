<?php
// Génère les INSERT des données FICTIVES du portail (30 étudiants, 6 matières, notes).
// Usage : php donnees-fictives.php | sudo mariadb portail_db
// Mot de passe commun de démonstration : Etudiant2026!
declare(strict_types=1);
mt_srand(2026); // résultats reproductibles

$prenoms = ['Alpha','Bella','Cyril','Diane','Eric','Fanny','Gael','Hawa','Ivan','Jade',
            'Kevin','Lina','Marc','Nora','Oscar','Paula','Quentin','Rita','Samy','Tina',
            'Ulrich','Vera','Willy','Xena','Yohan','Zoe','Aline','Boris','Carine','Dylan'];
$noms = ['ESSAI','FICTIF','EXEMPLE','DEMO','TEST','MODELE'];
$filieres = [['Licence Informatique','L3'], ['Licence Réseaux','L2'], ['BTS Génie logiciel','BTS2']];
$matieres = [['INF301','Administration système',4], ['INF302','Réseaux',3], ['INF303','Bases de données',3],
             ['INF304','Développement web',4], ['INF305','Sécurité informatique',3], ['GEN301','Anglais',2]];

$q = fn(string $s): string => "'" . str_replace(["\\", "'"], ["\\\\", "\\'"], $s) . "'";
$hash = password_hash('Etudiant2026!', PASSWORD_DEFAULT);

echo "SET NAMES utf8mb4;\nSTART TRANSACTION;\n";
foreach ($matieres as [$c, $i, $k]) {
    echo "INSERT IGNORE INTO matieres (code, intitule, coefficient) VALUES ({$q($c)}, {$q($i)}, $k);\n";
}
for ($n = 1; $n <= 30; $n++) {
    $mat = sprintf('IUC24%03d', $n);
    [$fil, $niv] = $filieres[$n % 3];
    $nom = $noms[$n % count($noms)];
    echo "INSERT IGNORE INTO etudiants (matricule, nom, prenom, filiere, niveau, mdp_hash) VALUES "
       . "({$q($mat)}, {$q($nom)}, {$q($prenoms[$n - 1])}, {$q($fil)}, {$q($niv)}, {$q($hash)});\n";
    foreach (['S5', 'S6'] as $sem) {
        foreach ($matieres as [$c]) {
            $note = number_format(mt_rand(600, 1900) / 100, 2, '.', '');
            echo "INSERT IGNORE INTO notes (etudiant_id, matiere_id, semestre, note) SELECT e.id, m.id, "
               . "{$q($sem)}, $note FROM etudiants e, matieres m WHERE e.matricule={$q($mat)} AND m.code={$q($c)};\n";
        }
    }
}
echo "COMMIT;\n";
