<?php
// Page de connexion du portail étudiant
declare(strict_types=1);
require dirname(__DIR__) . '/app/bootstrap.php';

if (etudiant_connecte()) {
    header('Location: notes.php');
    exit;
}

$erreur = null;
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    csrf_verifier();
    $matricule = trim((string) ($_POST['matricule'] ?? ''));
    $mdp = (string) ($_POST['mdp'] ?? '');

    if (trop_de_tentatives()) {
        http_response_code(429);
        journal_auth('ECHEC', $matricule);
        $erreur = 'Trop de tentatives. Réessayez dans ' . FENETRE_MINUTES . ' minutes.';
    } else {
        // Requête préparée : la saisie n'est jamais collée dans le SQL
        $st = db()->prepare('SELECT id, mdp_hash FROM etudiants WHERE matricule = ? AND actif = 1');
        $st->execute([$matricule]);
        $u = $st->fetch();
        // Même traitement si le compte n'existe pas (pas d'indice pour l'attaquant)
        // (hash factice valide : le temps de réponse est le même, compte existant ou non)
        $hash = $u['mdp_hash'] ?? '$2y$10$5VOsMTcaEEGY/Z9PJw9rVuiapUqGnRNGy1BzycxRC.vWDBmQb93SG';
        if (password_verify($mdp, $hash) && $u) {
            session_regenerate_id(true);          // contre la fixation de session
            $_SESSION['etudiant_id'] = (int) $u['id'];
            $_SESSION['csrf'] = bin2hex(random_bytes(32));
            noter_tentative($matricule, true);
            if (password_needs_rehash($u['mdp_hash'], PASSWORD_DEFAULT)) {
                db()->prepare('UPDATE etudiants SET mdp_hash = ? WHERE id = ?')
                    ->execute([password_hash($mdp, PASSWORD_DEFAULT), $u['id']]);
            }
            header('Location: notes.php');
            exit;
        }
        noter_tentative($matricule, false);
        $erreur = 'Matricule ou mot de passe incorrect.';
    }
}

entete('Connexion');
?>
<section class="carte etroite">
  <h1>Connexion</h1>
  <p class="discret">Consultez vos notes et déposez vos documents.</p>
  <?php if ($erreur): ?><p class="erreur"><?= e($erreur) ?></p><?php endif; ?>
  <form method="post" action="index.php" autocomplete="on">
    <?= csrf_champ() ?>
    <label for="matricule">Matricule</label>
    <input id="matricule" name="matricule" required maxlength="20" pattern="[A-Za-z0-9]+"
           value="<?= e($_POST['matricule'] ?? '') ?>" placeholder="IUC24001">
    <label for="mdp">Mot de passe</label>
    <input id="mdp" name="mdp" type="password" required maxlength="128">
    <button type="submit">Se connecter</button>
  </form>
  <p class="discret">Démonstration : matricule IUC24001 à IUC24030 — mot de passe Etudiant2026!</p>
</section>
<?php pied();
