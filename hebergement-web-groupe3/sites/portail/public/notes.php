<?php
// Consultation des notes (lecture seule, uniquement celles de l'étudiant connecté)
declare(strict_types=1);
require dirname(__DIR__) . '/app/bootstrap.php';
$etu = exiger_connexion();

$st = db()->prepare(
    'SELECT n.semestre, m.code, m.intitule, m.coefficient, n.note
       FROM notes n JOIN matieres m ON m.id = n.matiere_id
      WHERE n.etudiant_id = ?
   ORDER BY n.semestre, m.code'
);
$st->execute([$etu['id']]);
$parSemestre = [];
foreach ($st->fetchAll() as $l) {
    $parSemestre[$l['semestre']][] = $l;
}

entete('Mes notes', $etu);
?>
<section class="carte">
  <h1>Bonjour <?= e($etu['prenom']) ?> <?= e($etu['nom']) ?></h1>
  <p class="discret">Matricule <?= e($etu['matricule']) ?> · <?= e($etu['filiere']) ?> (<?= e($etu['niveau']) ?>)</p>
</section>

<?php if (!$parSemestre): ?>
  <section class="carte"><p>Aucune note publiée pour le moment.</p></section>
<?php endif; ?>

<?php foreach ($parSemestre as $sem => $lignes):
    $total = 0.0; $coefs = 0;
    foreach ($lignes as $l) { $total += (float) $l['note'] * (int) $l['coefficient']; $coefs += (int) $l['coefficient']; }
    $moy = $coefs ? $total / $coefs : 0.0;
?>
<section class="carte">
  <h2>Semestre <?= e($sem) ?></h2>
  <table>
    <thead><tr><th>Code</th><th>Matière</th><th>Coef.</th><th>Note /20</th></tr></thead>
    <tbody>
    <?php foreach ($lignes as $l): ?>
      <tr class="<?= (float) $l['note'] < 10 ? 'faible' : '' ?>">
        <td><?= e($l['code']) ?></td><td><?= e($l['intitule']) ?></td>
        <td><?= (int) $l['coefficient'] ?></td><td><?= e(number_format((float) $l['note'], 2, ',', '')) ?></td>
      </tr>
    <?php endforeach; ?>
    </tbody>
    <tfoot><tr><th colspan="3">Moyenne pondérée</th>
      <th class="<?= $moy >= 10 ? 'admis' : 'faible' ?>"><?= e(number_format($moy, 2, ',', '')) ?></th></tr></tfoot>
  </table>
  <p class="discret">Décision : <?= $moy >= 10 ? 'semestre validé' : 'semestre non validé' ?></p>
</section>
<?php endforeach; ?>
<?php pied();
