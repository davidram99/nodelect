# 🚢 Publicar una Release

`install.ps1` descarga los archivos de la última [GitHub Release](https://github.com/davidram99/nodelect/releases/latest). Esta guía explica cómo prepararlos.

## 1. Generar la release

Requisitos: los de la [Guía de Compilación](./compile.md) (uv, GCC en el PATH y Nuitka). Desde la raíz del proyecto, en PowerShell:

```powershell
.\scripts\build_release.ps1
```

El script compila los shims y `nodelect.exe`, y genera en `dist\`:

- `nodelect-windows.zip`
- `nodelect-windows.zip.sha256`

La versión se define solo en `src/nodelect/__init__.py` (`__version__`); `pyproject.toml` la lee de ahí.

## 2. Publicar

Crea una Release en GitHub con el tag `v<versión>` (por ejemplo `v0.2.0`) y sube **ambos archivos** con exactamente esos nombres, ya que `install.ps1` los busca en `releases/latest/download/` y `nodelect self-update` compara el tag con `__version__`.

## Probar sin publicar

`install.ps1` acepta la variable de entorno `NODELECT_BASE_URL` para descargar desde otra URL, por ejemplo un servidor local que sirva el contenido de `dist\`:

```powershell
uv run python -m http.server 8765 --directory dist
```

En otra terminal:

```powershell
$env:NODELECT_BASE_URL = "http://127.0.0.1:8765"
.\install.ps1
```

> Esto instala en tu `%LOCALAPPDATA%\nodelect` y modifica tu PATH de usuario.
