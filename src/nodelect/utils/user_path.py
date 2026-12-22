import ctypes
import os
import winreg
from ctypes import wintypes
from pathlib import Path

_HWND_BROADCAST = 0xFFFF
_WM_SETTINGCHANGE = 0x001A
_SMTO_ABORTIFHUNG = 0x0002


def _normalize(path: str) -> str:
    return os.path.normcase(os.path.expandvars(path.strip())).rstrip("\\")


def remove_from_user_path(directories: list[Path]) -> None:
    targets = {_normalize(str(directory)) for directory in directories}
    access = winreg.KEY_READ | winreg.KEY_SET_VALUE
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment", 0, access) as key:
        try:
            current, _ = winreg.QueryValueEx(key, "Path")
        except FileNotFoundError:
            return

        tokens = [token.strip() for token in current.split(";") if token.strip()]
        kept = [token for token in tokens if _normalize(token) not in targets]
        if len(kept) == len(tokens):
            return

        if kept:
            winreg.SetValueEx(key, "Path", 0, winreg.REG_EXPAND_SZ, ";".join(kept))
        else:
            winreg.DeleteValue(key, "Path")


def broadcast_environment_change() -> None:
    user32 = ctypes.WinDLL("user32", use_last_error=True)
    user32.SendMessageTimeoutW.argtypes = [
        wintypes.HWND,
        wintypes.UINT,
        wintypes.WPARAM,
        wintypes.LPCWSTR,
        wintypes.UINT,
        wintypes.UINT,
        ctypes.POINTER(ctypes.c_size_t),
    ]
    user32.SendMessageTimeoutW.restype = ctypes.c_size_t
    result = ctypes.c_size_t()
    user32.SendMessageTimeoutW(
        _HWND_BROADCAST,
        _WM_SETTINGCHANGE,
        0,
        "Environment",
        _SMTO_ABORTIFHUNG,
        5000,
        ctypes.byref(result),
    )
