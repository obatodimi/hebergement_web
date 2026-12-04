<?php
declare(strict_types=1);
require dirname(__DIR__) . '/app/bootstrap.php';
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {   // déconnexion en POST + CSRF uniquement
    header('Location: index.php');
    exit;
}
csrf_verifier();
$_SESSION = [];
$p = session_get_cookie_params();
setcookie(session_name(), '', ['expires' => time() - 3600, 'path' => $p['path'],
    'secure' => $p['secure'], 'httponly' => true, 'samesite' => 'Strict']);
session_destroy();
session_start();
$_SESSION['flash'] = 'Vous êtes déconnecté.';
header('Location: index.php');
