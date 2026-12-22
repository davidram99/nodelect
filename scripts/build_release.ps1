# build_release.ps1
# Compila nodelect y los shims, y genera el paquete de release en un solo paso.
# Requisitos: ver docs/compile.md (uv, GCC/MinGW-w64 en el PATH y Nuitka).

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent

function Invoke-Step([string]$Name, [scriptblock]$Command) {
    Write-Host ""
    Write-Host "==> $Name" -ForegroundColor Cyan
    & $Command
    if ($LASTEXITCODE -ne 0) {
        throw "Ha fallado el paso: $Name (código $LASTEXITCODE)"
    }
}

Push-Location $root
try {
    # Limpiar compilaciones anteriores
    if (Test-Path "$root\dist") {
        Remove-Item -Recurse -Force "$root\dist"
    }

    Invoke-Step "Compilando shims" { & "$root\shims\build.bat" }

    Invoke-Step "Compilando nodelect.exe" {
        uv run python -m nuitka `
            --mode=standalone `
            --windows-icon-from-ico=assets/icon.ico `
            --output-dir=dist `
            --output-filename=nodelect.exe `
            src/nodelect/cli.py
    }

    Invoke-Step "Generando paquete de release" { & "$PSScriptRoot\package_release.ps1" }

    Write-Host ""
    Write-Host "Release lista en $root\dist" -ForegroundColor Green
}
finally {
    Pop-Location
}
