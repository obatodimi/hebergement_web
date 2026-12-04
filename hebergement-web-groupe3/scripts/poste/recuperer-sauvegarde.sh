#!/bin/bash
# =====================================================================
#  recuperer-sauvegarde.sh — Copie HORS SITE (règle 3-2-1), lancée depuis le PC de
#  Tayouo (ou de Pelmbia, suppléant) chaque dimanche.
#  Usage : bash recuperer-sauvegarde.sh            (utilise l'alias ssh "srv")
#  Ensuite : déposer le fichier .gpg sur un stockage en ligne (Google Drive, Mega…) :
#  il est chiffré (AES-256), le fournisseur ne peut pas le lire.
# =====================================================================
set -euo pipefail
DEST=~/sauvegardes-iuc
mkdir -p "$DEST"
rsync -av --progress srv:/backup/export/ "$DEST/"
# Garder les 4 dernières semaines sur le PC
ls -1t "$DEST"/*.gpg 2>/dev/null | tail -n +5 | xargs -r rm -f
echo; ls -lh "$DEST"
cat <<'EOF'

Pour VÉRIFIER qu'une copie est lisible (test mensuel) :
  gpg --decrypt sauvegarde-XXXX.tar.gpg | tar -tvf - | head
  (phrase de passe : dans le gestionnaire de mots de passe, entrée "GPG sauvegardes")
EOF
