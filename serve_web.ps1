# Build versi web lalu buka di jaringan WiFi supaya bisa dites dari iPhone (Safari).
# Jalankan dari folder project:  .\serve_web.ps1
# Lalu di iPhone (WiFi yang sama) buka: http://<IP-laptop>:8080

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

flutter build web --release

$ip = (Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.InterfaceAlias -match 'Wi-?Fi' -and $_.IPAddress -notlike '169.254*' } |
    Select-Object -First 1).IPAddress
Write-Host ""
Write-Host "Buka di iPhone:  http://$($ip):8080" -ForegroundColor Green
Write-Host "Tekan Ctrl+C untuk berhenti."
Write-Host ""

python -m http.server 8080 --bind 0.0.0.0 --directory build/web
