#!/bin/bash
# ÉTAPE 4 — SSH : root interdit, mots de passe interdits, seuls les groupes autorisés.
# Responsable : Pelmbia (+ Tchinda)  |  Usage : sudo bash scripts/serveur/04-ssh-durcissement.sh
# GARDER UNE SESSION SSH OUVERTE + LA CONSOLE DE LA VM pendant l'opération.
source "$(dirname "$0")/../lib.sh"
exiger_root; charger_config

# Sécurité : refuser si l'utilisateur courant n'a pas de clé (sinon on se bloque dehors)
U="${SUDO_USER:-}"
[ -n "$U" ] && [ -s "/home/$U/.ssh/authorized_keys" ] || fail "Le compte $U n'a pas de clé installée : abandon (tu te bloquerais dehors)."

install -m 644 "$KIT_DIR/configs/ssh/10-securite.conf" /etc/ssh/sshd_config.d/10-securite.conf
sshd -t || { rm -f /etc/ssh/sshd_config.d/10-securite.conf; fail "Configuration SSH invalide : annulée"; }
systemctl reload ssh

ok "SSH durci. Valeurs effectives :"
sshd -T | grep -Ei '^(permitrootlogin|passwordauthentication|kbdinteractiveauthentication|maxauthtries|allowgroups|x11forwarding)'
warn "Teste MAINTENANT dans un NOUVEAU terminal : ssh $U@serveur. Ne ferme pas l'ancienne session avant."
journal_changement "SSH durci (root et mot de passe refusés)"
