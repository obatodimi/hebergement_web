<?php
// Dépôt de documents : PDF uniquement, 2 Mo max, nom aléatoire, stockage HORS de public/
declare(strict_types=1);
require dirname(__DIR__) . '/app/bootstrap.php';
$etu = exiger_connexion();

$message = null; $erreur = null;
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    csrf_verifier();
    $f = $_FILES['document'] ?? null;
    try {
        if (!$f || !is_array($f) || ($f['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) {
            throw new RuntimeException('Aucun fichier reçu.');
        }
        if ($f['error'] === UPLOAD_ERR_INI_SIZE || $f['error'] === UPLOAD_ERR_FORM_SIZE || $f['size'] > TAILLE_MAX_DOC) {
            throw new RuntimeException('Fichier refusé : 2 Mo maximum.');
        }
        if ($f['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($f['tmp_name'])) {
            throw new RuntimeException('Envoi échoué, réessayez.');
        }
        // 1) Extension déclarée  2) type réel détecté par le serveur  3) signature %PDF-
        $ext = strtolower(pathinfo((string) $f['name'], PATHINFO_EXTENSION));
        $mime = (new finfo(FILEINFO_MIME_TYPE))->file($f['tmp_name']);
        $debut = (string) file_get_contents($f['tmp_name'], false, null, 0, 5);
        if ($ext !== 'pdf' || $mime !== 'application/pdf' || $debut !== '%PDF-') {
            throw new RuntimeException('Fichier refusé : seuls les PDF sont acceptés.');
        }
        // Nombre de documents limité par étudiant (évite de remplir le disque)
        $st = db()->prepare('SELECT COUNT(*) FROM documents WHERE etudiant_id = ?');
        $st->execute([$etu['id']]);
        if ((int) $st->fetchColumn() >= 20) {
            throw new RuntimeException('Limite de 20 documents atteinte.');
        }

        $nomStockage = bin2hex(random_bytes(16)) . '.pdf';   // jamais le nom envoyé par l'utilisateur
        $dest = rtrim($CONFIG['stockage'], '/') . '/' . $nomStockage;
        if (!move_uploaded_file($f['tmp_name'], $dest)) {
            throw new RuntimeException('Enregistrement impossible (droits du dossier de stockage ?).');
        }
        chmod($dest, 0640);
        $nomAffiche = mb_substr(preg_replace('/[^\p{L}\p{N} ._()-]/u', '_', basename((string) $f['name'])), 0, 200);
        db()->prepare('INSERT INTO documents (etudiant_id, nom_original, nom_stockage, taille, sha256) VALUES (?, ?, ?, ?, ?)')
            ->execute([$etu['id'], $nomAffiche, $nomStockage, filesize($dest), hash_file('sha256', $dest)]);
        $message = 'Document « ' . $nomAffiche . ' » déposé.';
    } catch (RuntimeException $ex) {
        $erreur = $ex->getMessage();
    }
}

$st = db()->prepare('SELECT id, nom_original, taille, depose_le FROM documents WHERE etudiant_id = ? ORDER BY depose_le DESC');
$st->execute([$etu['id']]);
$docs = $st->fetchAll();

entete('Mes documents', $etu);
?>
<section class="carte">
  <h1>Déposer un document</h1>
  <?php if ($message): ?><p class="succes"><?= e($message) ?></p><?php endif; ?>
  <?php if ($erreur): ?><p class="erreur"><?= e($erreur) ?></p><?php endif; ?>
  <form method="post" action="depot.php" enctype="multipart/form-data">
    <?= csrf_champ() ?>
    <input type="hidden" name="MAX_FILE_SIZE" value="<?= TAILLE_MAX_DOC ?>">
    <label for="document">Fichier PDF (2 Mo maximum)</label>
    <input id="document" name="document" type="file" accept="application/pdf,.pdf" required>
    <button type="submit">Déposer</button>
  </form>
</section>
<section class="carte">
  <h2>Mes documents déposés</h2>
  <?php if (!$docs): ?><p class="discret">Aucun document.</p><?php else: ?>
  <table>
    <thead><tr><th>Nom</th><th>Taille</th><th>Déposé le</th><th></th></tr></thead>
    <tbody>
    <?php foreach ($docs as $d): ?>
      <tr><td><?= e($d['nom_original']) ?></td>
          <td><?= e(number_format($d['taille'] / 1024, 0, ',', ' ')) ?> Ko</td>
          <td><?= e(date('d/m/Y H:i', strtotime($d['depose_le']))) ?></td>
          <td><a href="telecharger.php?id=<?= (int) $d['id'] ?>">Télécharger</a></td></tr>
    <?php endforeach; ?>
    </tbody>
  </table>
  <?php endif; ?>
</section>
<?php pied();
