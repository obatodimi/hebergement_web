<?php
/**
 * Portail étudiant — noyau commun (inclus par chaque page de public/).
 * Règles de sécurité appliquées partout :
 *  - requêtes préparées (PDO) contre l'injection SQL
 *  - htmlspecialchars à l'affichage (fonction e()) contre le XSS
 *  - jeton CSRF sur chaque formulaire POST
 *  - session : cookie Secure/HttpOnly/SameSite, régénération de l'identifiant à la connexion,
 *    expiration après 30 min d'inactivité
 *  - limitation des tentatives de connexion + journal lu par Fail2ban
 */
declare(strict_types=1);

const INACTIVITE_MAX = 1800;          // 30 minutes
const TENTATIVES_MAX = 5;             // échecs tolérés…
const FENETRE_MINUTES = 15;           // …sur 15 minutes, par adresse IP
const TAILLE_MAX_DOC = 2 * 1024 * 1024; // 2 Mo

// ---------- Configuration (secrets hors du dossier public et hors de Git) ----------
$cfgFichier = __DIR__ . '/config.local.php';
$CONFIG = is_file($cfgFichier) ? require $cfgFichier : [
    'db_dsn'  => getenv('PORTAIL_DSN') ?: 'mysql:host=localhost;dbname=portail_db;charset=utf8mb4',
    'db_user' => getenv('PORTAIL_USER') ?: 'portail_user',
    'db_pass' => getenv('PORTAIL_PASS') ?: '',
    'stockage' => getenv('PORTAIL_STOCKAGE') ?: dirname(__DIR__) . '/stockage',
    'journal_auth' => getenv('PORTAIL_JOURNAL') ?: '/var/log/portail/auth.log',
];

// ---------- Session ----------
$https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off');
session_name('PORTAILSESS');
session_set_cookie_params([
    'lifetime' => 0, 'path' => '/', 'secure' => $https, 'httponly' => true, 'samesite' => 'Strict',
]);
ini_set('session.use_strict_mode', '1');
session_start();

if (isset($_SESSION['derniere_activite']) && time() - $_SESSION['derniere_activite'] > INACTIVITE_MAX) {
    $_SESSION = [];
    session_destroy();
    session_start();
    $_SESSION['flash'] = 'Session expirée après 30 minutes d\'inactivité.';
}
$_SESSION['derniere_activite'] = time();

header('X-Content-Type-Options: nosniff');
header('X-Frame-Options: SAMEORIGIN');
header('Referrer-Policy: same-origin');
header('Cache-Control: no-store');   // pages personnelles : jamais en cache

// ---------- Outils ----------
function db(): PDO
{
    static $pdo = null;
    global $CONFIG;
    if ($pdo === null) {
        $pdo = new PDO($CONFIG['db_dsn'], $CONFIG['db_user'], $CONFIG['db_pass'], [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,   // vraies requêtes préparées côté serveur
        ]);
    }
    return $pdo;
}

/** Échappe pour l'affichage HTML (anti-XSS). */
function e(?string $s): string
{
    return htmlspecialchars((string) $s, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

function csrf_jeton(): string
{
    if (empty($_SESSION['csrf'])) {
        $_SESSION['csrf'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['csrf'];
}

function csrf_champ(): string
{
    return '<input type="hidden" name="csrf" value="' . e(csrf_jeton()) . '">';
}

/** Arrête la requête si le jeton CSRF est absent ou faux. */
function csrf_verifier(): void
{
    $recu = $_POST['csrf'] ?? '';
    if (!is_string($recu) || empty($_SESSION['csrf']) || !hash_equals($_SESSION['csrf'], $recu)) {
        http_response_code(403);
        exit('Requête refusée (jeton de sécurité invalide). Rechargez la page.');
    }
}

function ip_client(): string
{
    return $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';
}

/** Ligne lue par Fail2ban (filtre portail-auth). */
function journal_auth(string $statut, string $matricule): void
{
    global $CONFIG;
    $matricule = preg_replace('/[^A-Za-z0-9_-]/', '?', substr($matricule, 0, 20));
    $ligne = sprintf("%s %s ip=%s matricule=%s\n", date('c'), $statut, ip_client(), $matricule);
    @file_put_contents($CONFIG['journal_auth'], $ligne, FILE_APPEND | LOCK_EX);
}

function trop_de_tentatives(): bool
{
    $st = db()->prepare('SELECT COUNT(*) FROM tentatives_connexion
                         WHERE ip = ? AND succes = 0 AND tente_le > NOW() - INTERVAL ? MINUTE');
    $st->execute([ip_client(), FENETRE_MINUTES]);
    return (int) $st->fetchColumn() >= TENTATIVES_MAX;
}

function noter_tentative(string $matricule, bool $succes): void
{
    db()->prepare('INSERT INTO tentatives_connexion (ip, matricule, succes) VALUES (?, ?, ?)')
        ->execute([ip_client(), substr($matricule, 0, 20), $succes ? 1 : 0]);
    journal_auth($succes ? 'SUCCES' : 'ECHEC', $matricule);
    if (random_int(1, 50) === 1) {   // ménage occasionnel
        db()->exec('DELETE FROM tentatives_connexion WHERE tente_le < NOW() - INTERVAL 7 DAY');
    }
}

function etudiant_connecte(): ?array
{
    if (empty($_SESSION['etudiant_id'])) {
        return null;
    }
    $st = db()->prepare('SELECT id, matricule, nom, prenom, filiere, niveau FROM etudiants WHERE id = ? AND actif = 1');
    $st->execute([$_SESSION['etudiant_id']]);
    return $st->fetch() ?: null;
}

function exiger_connexion(): array
{
    $etu = etudiant_connecte();
    if ($etu === null) {
        header('Location: index.php');
        exit;
    }
    return $etu;
}

function entete(string $titre, ?array $etu = null): void
{
    $flash = $_SESSION['flash'] ?? null;
    unset($_SESSION['flash']);
    echo '<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">'
       . '<meta name="viewport" content="width=device-width, initial-scale=1">'
       . '<title>' . e($titre) . ' · Portail étudiant</title>'
       . '<link rel="stylesheet" href="assets/style.css"></head><body>'
       . '<header class="barre"><div class="marque">Portail étudiant</div>';
    if ($etu) {
        echo '<nav><a href="notes.php">Mes notes</a><a href="depot.php">Mes documents</a>'
           . '<form method="post" action="deconnexion.php" class="inline">' . csrf_champ()
           . '<button class="lien">Déconnexion</button></form></nav>';
    }
    echo '</header><main>';
    if ($flash) {
        echo '<p class="info">' . e($flash) . '</p>';
    }
}

function pied(): void
{
    echo '</main><footer>Données fictives — projet « Gestion et hébergement web », Groupe 3</footer></body></html>';
}
