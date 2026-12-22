# ⚠️ EN DESARROLLO - ESTA APLICACIÓN AÚN NO ESTÁ LISTA PARA USO GENERAL, ESTA SIENDO DESARROLLADA ACTIVAMENTE Y PUEDE CONTENER (CASI SEGURO), ERRORES Y/O FALTA DE FUNCIONALIDADES.

# ⚠️ IN DEVELOPMENT - THIS APPLICATION IS NOT YET READY FOR GENERAL USE, IT IS BEING ACTIVELY DEVELOPED AND MAY CONTAIN (ALMOST CERTAINLY) BUGS AND/OR LACK OF FUNCTIONALITIES.


<div align="center">
  <img src="./assets/icon.png" alt="nodelect logo" width="128"/>
  
  # nodelect
  
  **A fast and lightweight Node.js version manager**
</div>

---

Bienvenido a **nodelect**, un gestor de versiones de Node.js rápido y ligero para entornos Windows.

## 📦 Características

- Gestión y cambio rápido entre múltiples versiones de Node.js.
- Binario único sin dependencias en el sistema del usuario (compilado con Nuitka).
- Implementación de Shims rápidos para un rendimiento óptimo de las herramientas CLI.

## 🛠️ Desarrollo y Compilación

Si deseas contribuir o compilar tu propio ejecutable desde el código fuente, por favor revisa las instrucciones detalladas:

👉 **[Ver Guía de Compilación](./docs/compile.md)**
👉 **[Ver Guía de Publicación de Releases](./docs/release.md)**

## 🚀 Instalación y Uso

Abre PowerShell y ejecuta:

```powershell
irm https://raw.githubusercontent.com/davidram99/nodelect/main/install.ps1 | iex
```

Esto instala la última versión en `%LOCALAPPDATA%\nodelect` y lo añade al PATH de usuario. Si no se reconoce el comando `nodelect`, abre una nueva terminal.

Para actualizar, ejecuta:

```powershell
nodelect self-update
```

Para desinstalar nodelect:

```powershell
nodelect self-uninstall
```

Pregunta antes de borrar y te deja elegir si eliminar también las versiones de Node.js. Opciones: `--yes` (sin confirmación) y `--keep-versions` (conserva las versiones instaladas).

Ambos comandos se detienen y avisan si hay procesos usando nodelect (por ejemplo, un `node` en ejecución).

## 📄 Licencia

Este proyecto está distribuido bajo los términos de la licencia [MIT](./LICENSE).
