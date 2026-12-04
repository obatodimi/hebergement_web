# Inventaire du poste Windows. Clic droit > Exécuter avec PowerShell, ou :
#   powershell -ExecutionPolicy Bypass -File inventaire-windows.ps1 > inventaire-PRENOM.txt
"== Inventaire du poste de $env:USERNAME — $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
$os = Get-CimInstance Win32_OperatingSystem
"Système : $($os.Caption) $($os.Version) $($os.OSArchitecture)"
"RAM : {0:N1} Go" -f ($os.TotalVisibleMemorySize / 1MB)
$d = Get-PSDrive C; "Disque C libre : {0:N1} Go" -f ($d.Free / 1GB)
$cpu = Get-CimInstance Win32_Processor
"Processeur : $($cpu.Name)"
"Virtualisation activée dans le BIOS : $($cpu.VirtualizationFirmwareEnabled)"
foreach ($o in 'git','ssh','code','VBoxManage','tailscale','wsl') {
  if (Get-Command $o -ErrorAction SilentlyContinue) { "  [x] $o" } else { "  [ ] $o" }
}
if (Test-Path "$env:USERPROFILE\.ssh\id_ed25519.pub") { "Clé SSH : présente" } else { "Clé SSH : à créer (ssh-keygen -t ed25519)" }
