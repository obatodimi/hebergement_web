#!/bin/bash
# =====================================================================
#  test-securite-portail.sh — Tests d'injection, XSS, envoi de fichier piégé, CSRF
#  UNIQUEMENT sur notre serveur. Usage : bash test-securite-portail.sh portail.local
#  Chaque test affiche RÉUSSI si l'attaque est BLOQUÉE.
# =====================================================================
B="${1:-portail.local}"; [[ "$B" == http* ]] || B="https://$B"
J=$(mktemp); T=$(mktemp -d); OKC=0; KOC=0
res() { if [ "$1" = ok ]; then echo "  ✅ RÉUSSI : $2"; OKC=$((OKC+1)); else echo "  ❌ ÉCHEC  : $2"; KOC=$((KOC+1)); fi; }
jeton() { curl -sk -c "$J" -b "$J" "$B/$1" | grep -oP 'name="csrf" value="\K[^"]+' | head -1; }

echo "== 1. Injection SQL sur la connexion"
C=$(jeton index.php)
R=$(curl -sk -c "$J" -b "$J" -o /dev/null -w '%{redirect_url}' --data-urlencode "csrf=$C" \
     --data-urlencode "matricule=' OR '1'='1" --data-urlencode "mdp=' OR '1'='1" "$B/index.php")
[[ "$R" != *notes.php* ]] && res ok "connexion refusée avec ' OR '1'='1" || res ko "injection acceptée !"

echo "== 2. Formulaire sans jeton CSRF"
R=$(curl -sk -b "$J" -o /dev/null -w '%{http_code}' --data "matricule=IUC24001&mdp=Etudiant2026!" "$B/index.php")
[ "$R" = 403 ] || [ "$R" = 400 ] && res ok "requête sans jeton rejetée (HTTP $R)" || res ko "HTTP $R sans jeton"

echo "== 3. Connexion légitime (compte fictif)"
C=$(jeton index.php)
R=$(curl -sk -c "$J" -b "$J" -o /dev/null -w '%{redirect_url}' --data-urlencode "csrf=$C" \
     --data-urlencode "matricule=IUC24002" --data-urlencode "mdp=Etudiant2026!" "$B/index.php")
[[ "$R" == *notes.php* ]] && res ok "connexion normale fonctionne" || res ko "connexion normale impossible ($R)"

echo "== 4. XSS : le contenu affiché est échappé"
curl -sk -b "$J" "$B/notes.php" | grep -q '<script>' && res ko "balise <script> brute dans la page" \
  || res ok "aucune balise script injectée dans notes.php"

echo "== 5. Envoi d'un fichier .php déguisé"
printf '<?php system($_GET["c"]); ?>' > "$T/shell.pdf"; cp "$T/shell.pdf" "$T/shell.php"
C=$(jeton depot.php)
R=$(curl -sk -b "$J" -F "csrf=$C" -F "document=@$T/shell.php;type=application/pdf" "$B/depot.php")
echo "$R" | grep -qi 'refus\|seuls les PDF' && res ok "fichier .php refusé" || res ko "fichier .php accepté"
C=$(jeton depot.php)
R=$(curl -sk -b "$J" -F "csrf=$C" -F "document=@$T/shell.pdf;type=application/pdf" "$B/depot.php")
echo "$R" | grep -qi 'refus\|seuls les PDF' && res ok "faux PDF (contenu PHP) refusé" || res ko "faux PDF accepté"

echo "== 6. Accès direct aux dossiers sensibles"
for u in app/config.local.php stockage/ .git/config ../app/bootstrap.php; do
  R=$(curl -sk -o /dev/null -w '%{http_code}' "$B/$u")
  [ "$R" = 404 ] || [ "$R" = 403 ] && res ok "/$u -> HTTP $R" || res ko "/$u -> HTTP $R"
done

echo "== 7. Pages protégées sans session"
R=$(curl -sk -o /dev/null -w '%{http_code}' "$B/notes.php")
[ "$R" = 302 ] && res ok "notes.php redirige vers la connexion" || res ko "notes.php -> HTTP $R"

echo "== 8. En-têtes de sécurité"
H=$(curl -skI "$B/")
for h in strict-transport-security x-frame-options x-content-type-options content-security-policy; do
  echo "$H" | grep -qi "^$h" && res ok "en-tête $h présent" || res ko "en-tête $h absent"
done
echo "$H" | grep -qi '^server: apache/' && res ko "version d'Apache exposée" || res ok "version du serveur masquée"

echo; echo "Bilan : $OKC réussis, $KOC échecs"; rm -rf "$J" "$T"
