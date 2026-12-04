# Configure un poste Windows : fichier hosts + raccourci SSH "srv".
# Ouvrir PowerShell EN ADMINISTRATEUR puis :
#   powershell -ExecutionPolicy Bypass -File configurer-poste-windows.ps1 -IP 100.64.12.34 -Login tayouo
param([Parameter(Mandatory)][string]$IP, [Parameter(Mandatory)][string]$Login)

$hosts = "$env:SystemRoot\System32\drivers\etc\hosts"
Copy-Item $hosts "$hosts.bak" -Force
$lignes = Get-Content $hosts | Where-Object { $_ -notmatch '# projet-hebergement-groupe3$' }
$lignes += "$IP vitrine.local portail.local # projet-hebergement-groupe3"
Set-Content -Path $hosts -Value $lignes -Encoding ASCII
ipconfig /flushdns | Out-Null
Write-Host "hosts mis à jour"

$sshDir = "$env:USERPROFILE\.ssh"; New-Item -ItemType Directory -Force $sshDir | Out-Null
$cfg = "$sshDir\config"
if (-not (Test-Path $cfg) -or -not (Select-String -Path $cfg -Pattern '^Host srv$' -Quiet)) {
@"

Host srv
    HostName $IP
    User $Login
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60
    LocalForward 19999 localhost:19999
"@ | Add-Content -Path $cfg -Encoding ASCII
}
if (Test-Connection -ComputerName $IP -Count 1 -Quiet) { Write-Host "Serveur joignable -> ssh srv" }
else { Write-Host "Serveur injoignable : Tailscale connecté ? PC hôte allumé ?" }
