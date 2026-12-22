# install.ps1
# Instala Nodelect desde la última release de GitHub.
#
# Uso:
#   irm https://raw.githubusercontent.com/davidram99/nodelect/main/install.ps1 | iex
#
# Variable de entorno opcional (pruebas):
#   NODELECT_BASE_URL  Sustituye la URL de la que se descargan los archivos de la release.

function Install-Nodelect {
    $ErrorActionPreference = "Stop"
    $ProgressPreference = "SilentlyContinue"

    $appName    = "nodelect"
    $zipName    = "$appName-windows.zip"
    $hashName   = "$zipName.sha256"
    $baseUrl    = "https://github.com/davidram99/nodelect/releases/latest/download"
    $installDir = Join-Path $env:LOCALAPPDATA $appName
    $runId      = [guid]::NewGuid().ToString("N")
    $tempDir    = Join-Path ([IO.Path]::GetTempPath()) "$appName-install-$runId"
    $stagingDir = Join-Path (Split-Path $installDir -Parent) "$appName-staging-$runId"
    $backupDir  = Join-Path (Split-Path $installDir -Parent) "$appName-backup-$runId"

    if ($env:NODELECT_BASE_URL) {
        $baseUrl = $env:NODELECT_BASE_URL.TrimEnd("/")
    }

    # TLS 1.2 como mínimo y TLS 1.3 si la versión de .NET lo soporta
    $protocols = [Net.SecurityProtocolType]::Tls12
    if ([enum]::GetNames([Net.SecurityProtocolType]) -contains "Tls13") {
        $protocols = $protocols -bor [Net.SecurityProtocolType]::Tls13
    }
    [Net.ServicePointManager]::SecurityProtocol = $protocols

    function Add-ToUserPath([string]$Dir) {
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment", $true)
        try {
            # Se lee sin expandir variables para no aplanar entradas como %USERPROFILE%
            $current = $key.GetValue("Path", "", [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            $tokens  = @($current -split ";" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
            $target  = $Dir.TrimEnd("\")

            $exists = $tokens | Where-Object {
                [Environment]::ExpandEnvironmentVariables($_).TrimEnd("\") -ieq $target
            }
            if (-not $exists) {
                $key.SetValue("Path", (($tokens + $Dir) -join ";"), [Microsoft.Win32.RegistryValueKind]::ExpandString)
            }
        }
        finally {
            $key.Dispose()
        }

        # Aplica el cambio también a la terminal actual
        $inSession = @($env:Path -split ";") | Where-Object { $_.TrimEnd("\") -ieq $target }
        if (-not $inSession) {
            $env:Path = "$env:Path;$Dir"
        }
    }

    function Send-EnvironmentChange {
        if (-not ([System.Management.Automation.PSTypeName]"Nodelect.NativeMethods").Type) {
            Add-Type -Namespace Nodelect -Name NativeMethods -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam,
    string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@
        }

        $result = [UIntPtr]::Zero
        [Nodelect.NativeMethods]::SendMessageTimeout(
            [IntPtr]0xFFFF, 0x001A, [UIntPtr]::Zero, "Environment", 0x0002, 5000, [ref]$result
        ) | Out-Null
    }

    # Renombrado atómico: o se mueve el elemento entero o no se mueve nada
    function Move-Atomic([string]$Path, [string]$Destination) {
        if (Test-Path -LiteralPath $Path -PathType Container) {
            [IO.Directory]::Move($Path, $Destination)
        }
        else {
            [IO.File]::Move($Path, $Destination)
        }
    }

    function Install-Files([string]$Source, [string]$Target, [string]$Backup) {
        $required = @("nodelect.exe", "icon.ico", "shims\node.exe", "shims\npm.exe", "shims\npx.exe")
        foreach ($relative in $required) {
            if (-not (Test-Path (Join-Path $Source $relative))) {
                throw "El paquete descargado está incompleto: falta $relative."
            }
        }

        New-Item -ItemType Directory -Force -Path $Target, $Backup | Out-Null
        $backedUp = @()
        $placed   = @()
        try {
            # Todo excepto nodejs\ (versiones de Node del usuario) pertenece a la aplicación
            foreach ($item in @(Get-ChildItem -Force $Target | Where-Object { $_.Name -ne "nodejs" })) {
                Move-Atomic $item.FullName (Join-Path $Backup $item.Name)
                $backedUp += $item.Name
            }
            foreach ($item in @(Get-ChildItem -Force $Source)) {
                Move-Atomic $item.FullName (Join-Path $Target $item.Name)
                $placed += $item.Name
            }
        }
        catch {
            # Rollback: se retira lo nuevo y se restaura la instalación anterior
            foreach ($name in $placed) {
                Remove-Item -Recurse -Force (Join-Path $Target $name) -ErrorAction SilentlyContinue
            }
            foreach ($name in $backedUp) {
                Move-Atomic (Join-Path $Backup $name) (Join-Path $Target $name)
            }
            Remove-Item -Recurse -Force $Backup -ErrorAction SilentlyContinue
            throw "No se pudo instalar Nodelect; se ha conservado la instalación anterior. Si está en uso, cierra las terminales que ejecuten node, npm o npx e inténtalo de nuevo. $($_.Exception.Message)"
        }
    }

    try {
        New-Item -ItemType Directory -Force -Path $tempDir | Out-Null
        $zipPath  = Join-Path $tempDir $zipName
        $hashPath = Join-Path $tempDir $hashName

        Write-Host "Descargando Nodelect..."
        try {
            Invoke-WebRequest -UseBasicParsing -Uri "$baseUrl/$zipName"  -OutFile $zipPath
            Invoke-WebRequest -UseBasicParsing -Uri "$baseUrl/$hashName" -OutFile $hashPath
        }
        catch {
            throw "No se pudo descargar Nodelect desde $baseUrl : $($_.Exception.Message)"
        }

        Write-Host "Verificando integridad..."
        $expected = ((Get-Content -Raw $hashPath).Trim() -split "\s+")[0].ToLowerInvariant()
        $actual   = (Get-FileHash -Algorithm SHA256 $zipPath).Hash.ToLowerInvariant()
        if ($actual -ne $expected) {
            throw "La verificación de integridad ha fallado: el SHA256 no coincide."
        }

        Write-Host "Instalando en $installDir..."
        # Se extrae y valida en un directorio del mismo volumen antes de tocar la instalación actual
        Expand-Archive -Path $zipPath -DestinationPath $stagingDir -Force
        Install-Files -Source $stagingDir -Target $installDir -Backup $backupDir

        # Si el exe en ejecución impide borrar el respaldo, nodelect lo limpia en el siguiente arranque
        Remove-Item -Recurse -Force $backupDir -ErrorAction SilentlyContinue

        Add-ToUserPath (Join-Path $installDir "shims")
        Add-ToUserPath $installDir
        Send-EnvironmentChange

        Write-Host ""
        Write-Host "Nodelect instalado correctamente." -ForegroundColor Green
        & (Join-Path $installDir "nodelect.exe") --version
        Write-Host "Ejecuta 'nodelect' para empezar. Si no se reconoce, abre una nueva terminal."
    }
    finally {
        foreach ($dir in @($tempDir, $stagingDir)) {
            if (Test-Path $dir) {
                Remove-Item -Recurse -Force $dir
            }
        }
    }
}

Install-Nodelect
