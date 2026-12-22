# package_release.ps1
# Genera el paquete de release de Nodelect (.zip) y su checksum SHA256.
# Ambos archivos se publican en la GitHub Release y los descarga install.ps1.

$appName  = "nodelect"
$zipName  = "$appName-windows.zip"
$root     = Split-Path $PSScriptRoot -Parent
$distDir  = "$root\dist"
$tempDir  = "$distDir\$appName-package"
$zipPath  = "$distDir\$zipName"
$hashPath = "$zipPath.sha256"

Write-Host "Generando $zipName..."

# Limpiar temp si ya existe
if (Test-Path $tempDir) {
    Remove-Item -Recurse -Force $tempDir
}

# Crear estructura de carpetas
New-Item -ItemType Directory -Force -Path "$tempDir"        | Out-Null
New-Item -ItemType Directory -Force -Path "$tempDir\shims"  | Out-Null

# Copiar archivos
Copy-Item "$distDir\cli.dist\*"           "$tempDir\" -Recurse
Copy-Item "$distDir\shims\node.exe"       "$tempDir\shims\"
Copy-Item "$distDir\shims\npm.exe"        "$tempDir\shims\"
Copy-Item "$distDir\shims\npx.exe"        "$tempDir\shims\"
Copy-Item "$root\assets\icon.ico"         "$tempDir\"

# Generar ZIP (sobreescribe si ya existe)
if (Test-Path $zipPath) {
    Remove-Item -Force $zipPath
}
Compress-Archive -Path "$tempDir\*" -DestinationPath $zipPath

# Generar checksum SHA256 (formato: <hash>  <archivo>)
$hash = (Get-FileHash -Algorithm SHA256 $zipPath).Hash.ToLower()
"$hash  $zipName" | Set-Content -Encoding ascii $hashPath

# Limpiar carpeta temporal
Remove-Item -Recurse -Force $tempDir

Write-Host "Listo: $zipPath"
Write-Host "Listo: $hashPath"
