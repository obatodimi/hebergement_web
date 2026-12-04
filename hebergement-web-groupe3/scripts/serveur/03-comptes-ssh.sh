#!/bin/bash
# ÉTAPE 3 — Un compte par membre, clé SSH installée, groupes sudo + sshusers.
# Responsable : Pelmbia   |   Usage : sudo bash scripts/serveur/03-comptes-ssh.sh
# Prérequis : chaque clé publique dans cles-publiques/<nom>.pub (JAMAIS la clé privée)
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

getent group sshusers >/dev/null || groupadd sshusers
# Le compte qui lance le script doit garder l'accès SSH
[ -n "${SUDO_USER:-}" ] && usermod -aG sshusers "$SUDO_USER" && info "$SUDO_USER ajouté à sshusers"

for m in $MEMBRES; do
  cle="$KIT_DIR/cles-publiques/$m.pub"
  if ! id "$m" >/dev/null 2>&1; then
    adduser --disabled-password --gecos "Membre groupe 3" "$m"
    info "Compte $m créé. Il choisira son mot de passe sudo avec : sudo passwd $m (fait par l'admin)"
  fi
  usermod -aG sudo,sshusers "$m"
  if [ -s "$cle" ]; then
    grep -qE '^(ssh-ed25519|ssh-rsa|ecdsa-sha2)' "$cle" || fail "$cle ne ressemble pas à une clé PUBLIQUE"
    install -d -m 700 -o "$m" -g "$m" "/home/$m/.ssh"
    install -m 600 -o "$m" -g "$m" "$cle" "/home/$m/.ssh/authorized_keys"
    ok "Clé installée pour $m"
  else
    warn "Pas de clé pour $m ($cle) : il ne pourra pas se connecter après l'étape 4"
  fi
done

cat <<'EOF'

IMPORTANT : sudo demande un mot de passe. Pour chaque membre, définir un mot de passe
provisoire (sudo passwd NOM), le transmettre en privé, et le membre le change (passwd).

TEST OBLIGATOIRE avant l'étape 4 : chaque membre fait depuis son PC
   ssh NOM@IP_DU_SERVEUR
et confirme dans le groupe que la connexion par clé fonctionne.
EOF
journal_changement "Comptes membres + clés SSH"
