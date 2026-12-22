import json
import os
import shutil
import subprocess
import tempfile
import urllib.request
from pathlib import Path

from nodelect import __version__
from nodelect.config import BASE_DIR, INSTALL_SCRIPT_URL, NODEJS_DIR, RELEASES_API_URL
from nodelect.core.preflight import ensure_installed_copy, ensure_not_in_use


def _parse_version(tag: str) -> tuple[int, ...]:
    return tuple(int(part) for part in tag.removeprefix("v").split("."))


def _fetch_latest_tag() -> str:
    request = urllib.request.Request(
        RELEASES_API_URL,
        headers={"User-Agent": "nodelect", "Accept": "application/vnd.github+json"},
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)["tag_name"]


def _download_installer(target: Path) -> None:
    with urllib.request.urlopen(INSTALL_SCRIPT_URL, timeout=30) as response:
        content = response.read().decode("utf-8")
    # Con BOM, Windows PowerShell 5.1 interpreta bien los acentos
    target.write_text(content, encoding="utf-8-sig")


def cleanup_old_backups() -> None:
    """Borra copias de instalaciones anteriores que no se pudieron eliminar."""
    for leftover in BASE_DIR.parent.glob("nodelect-backup-*"):
        shutil.rmtree(leftover, ignore_errors=True)


def self_update() -> None:
    ensure_installed_copy()

    try:
        latest_tag = _fetch_latest_tag()
        latest = _parse_version(latest_tag)
        current = _parse_version(__version__)
    except (OSError, ValueError, KeyError) as e:
        print(f"No se pudo comprobar la última versión: {e}")
        return

    if latest <= current:
        print(f"Ya tienes la última versión de nodelect ({__version__}).")
        return

    ensure_not_in_use(ignore=NODEJS_DIR)

    print(f"Actualizando nodelect {__version__} -> {latest_tag}...")
    # Evita un fallo conocido cuando el proceso padre es PowerShell Core
    env = {k: v for k, v in os.environ.items() if k != "PSModulePath"}
    with tempfile.TemporaryDirectory() as tmp:
        script = Path(tmp) / "install.ps1"
        try:
            _download_installer(script)
            result = subprocess.run(
                [
                    "powershell.exe",
                    "-NoProfile",
                    "-ExecutionPolicy",
                    "Bypass",
                    "-File",
                    str(script),
                ],
                env=env,
                check=False,
            )
        except (OSError, ValueError) as e:
            print(f"No se pudo ejecutar el instalador: {e}")
            return

    if result.returncode != 0:
        print("La actualización ha fallado; se conserva la instalación anterior.")
