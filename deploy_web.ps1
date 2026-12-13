# Build versi web lalu upload ke GitHub Pages (branch gh-pages).
# Hasilnya online di https://mnevann.github.io/ktm-connect/
# Syarat: sudah login dengan `gh auth login`.
$root = $PSScriptRoot
$gh = 'C:\Program Files\GitHub CLI\gh.exe'
$out = Join-Path $env:TEMP 'ktm_pages'

Set-Location $root
flutter build web --release --base-href /ktm-connect/ 2>$null
if ($LASTEXITCODE -ne 0) { Write-Host 'Build web gagal'; exit 1 }

if (Test-Path $out) { Remove-Item -Recurse -Force $out -Confirm:$false }
Copy-Item -Recurse (Join-Path $root 'build\web') $out
New-Item -ItemType File (Join-Path $out '.nojekyll') | Out-Null

Set-Location $out
git init -q -b gh-pages
git config user.email (git -C $root config user.email)
git add -A
git commit -q -m "Deploy web $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
git remote add origin https://github.com/mnevann/ktm-connect.git
git -c credential.helper= -c "credential.helper=!'$($gh -replace '\\','/')' auth git-credential" push -f origin gh-pages
Set-Location $root
Write-Host 'Selesai. Tunggu 1-2 menit lalu buka https://mnevann.github.io/ktm-connect/'
