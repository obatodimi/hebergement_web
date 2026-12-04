#!/bin/bash
# Inventaire du poste (Linux ou macOS). Usage : bash inventaire.sh > inventaire-PRENOM.txt
echo "== Inventaire du poste de $(whoami) — $(date '+%F %T')"
if [ "$(uname)" = "Darwin" ]; then
  sw_vers; uname -m
  echo "RAM : $(( $(sysctl -n hw.memsize) / 1024 / 1024 / 1024 )) Go"
  df -h ~ | tail -1
  echo "Virtualisation : $(sysctl -n kern.hv_support 2>/dev/null | sed 's/1/disponible/;s/0/non disponible/')"
else
  grep PRETTY_NAME /etc/os-release; uname -m
  free -h | awk '/Mem/{print "RAM : "$2}'
  df -h ~ | tail -1
  N=$(grep -Ec '(vmx|svm)' /proc/cpuinfo)
  [ "$N" -gt 0 ] && echo "Virtualisation : disponible ($N cœurs)" || echo "Virtualisation : NON (activer VT-x/AMD-V dans le BIOS)"
fi
for o in git ssh code VBoxManage virt-manager vmrun tailscale; do
  command -v "$o" >/dev/null && echo "  [x] $o" || echo "  [ ] $o"
done
[ -f ~/.ssh/id_ed25519.pub ] && echo "Clé SSH : présente" || echo "Clé SSH : à créer (ssh-keygen -t ed25519)"
