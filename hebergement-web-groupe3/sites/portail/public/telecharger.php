<?php
// Téléchargement d'un document : uniquement par son propriétaire (contrôle d'accès)
declare(strict_types=1);
require dirname(__DIR__) . '/app/bootstrap.php';
$etu = exiger_connexion();

$id = filter_input(INPUT_GET, 'id', FILTER_VALIDATE_INT);
$st = db()->prepare('SELECT nom_original, nom_stockage FROM documents WHERE id = ? AND etudiant_id = ?');
$st->execute([$id ?: 0, $etu['id']]);
$doc = $st->fetch();
$chemin = $doc ? rtrim($CONFIG['stockage'], '/') . '/' . basename($doc['nom_stockage']) : null;

if (!$doc || !is_file($chemin)) {
    http_response_code(404);
    exit('Document introuvable.');
}
header('Content-Type: application/pdf');
header('Content-Length: ' . filesize($chemin));
header('Content-Disposition: attachment; filename="document.pdf"; filename*=UTF-8\'\'' . rawurlencode($doc['nom_original']));
readfile($chemin);
