import sys
from pathlib import Path

from nodelect.config import BASE_DIR, EXE_PATH
from nodelect.utils.processes import get_running_processes, is_running_from


def ensure_installed_copy() -> None:
    try:
        installed = is_running_from(EXE_PATH)
    except OSError as e:
        print(f"No se pudo comprobar la instalación: {e}")
        sys.exit(1)
    if not installed:
        print(
            f"Este comando solo funciona con la instalación de nodelect en {BASE_DIR}"
            " (instalada con install.ps1)."
        )
        sys.exit(1)


def ensure_not_in_use(directory: Path = BASE_DIR, ignore: Path | None = None) -> None:
    try:
        running = get_running_processes(directory, ignore)
    except OSError as e:
        print(f"No se pudo comprobar si hay procesos en uso: {e}")
        sys.exit(1)
    if not running:
        return

    print("No se puede continuar: hay procesos usando nodelect:")
    for pid, path in running:
        print(f"  - {path.name} (PID {pid}): {path}")
    print("Ciérralos e inténtalo de nuevo.")
    sys.exit(1)
