import os
import shutil
import sys
import tempfile
from pathlib import Path

from nodelect.config import APP_SHIMS_DIR, BASE_DIR, EXE_PATH, NODEJS_DIR
from nodelect.core.preflight import ensure_installed_copy, ensure_not_in_use
from nodelect.utils.user_path import broadcast_environment_change, remove_from_user_path


def _confirm(question: str) -> bool:
    answer = input(f"{question} [s/N]: ").strip().lower()
    return answer in {"s", "si", "sí", "y", "yes"}


def _remove_running_exe() -> bool:
    # Windows permite renombrar un exe en ejecución, pero no borrarlo
    target = Path(tempfile.gettempdir()) / f"nodelect-uninstall-{os.getpid()}.exe"
    try:
        os.replace(EXE_PATH, target)
    except OSError:
        return False
    return True


def self_uninstall(assume_yes: bool = False, keep_versions: bool = False) -> None:
    ensure_installed_copy()
    ensure_not_in_use(ignore=NODEJS_DIR)

    if not assume_yes:
        if not _confirm(f"¿Desinstalar nodelect de {BASE_DIR}?"):
            print("Desinstalación cancelada.")
            return
        if NODEJS_DIR.exists() and not keep_versions:
            keep_versions = not _confirm(
                "¿Eliminar también las versiones de Node.js instaladas?"
            )

    if NODEJS_DIR.exists() and not keep_versions:
        ensure_not_in_use(NODEJS_DIR)

    try:
        for item in BASE_DIR.iterdir():
            if item == EXE_PATH or (keep_versions and item == NODEJS_DIR):
                continue
            if item.is_dir():
                shutil.rmtree(item)
            else:
                item.unlink()
    except OSError as e:
        print(f"No se pudo eliminar {e.filename}: {e.strerror}")
        sys.exit(1)

    exe_removed = _remove_running_exe()
    try:
        BASE_DIR.rmdir()
    except OSError:
        pass

    remove_from_user_path([APP_SHIMS_DIR, BASE_DIR])
    broadcast_environment_change()

    print("nodelect desinstalado. Abre una nueva terminal para actualizar el PATH.")
    if not exe_removed:
        print(f"No se pudo eliminar {EXE_PATH}; bórralo manualmente.")
    if keep_versions and NODEJS_DIR.exists():
        print(f"Se han conservado las versiones de Node.js en {NODEJS_DIR}.")
