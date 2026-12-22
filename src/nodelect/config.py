from pathlib import Path

BASE_DIR = Path.home() / "AppData" / "Local" / "nodelect"
VERSIONS_DIR = BASE_DIR / "nodejs" / "versions"
SHIMS_DIR = BASE_DIR / "nodejs" / "shims"
CURRENT_FILE = BASE_DIR / "nodejs" / "current"
NODE_DIST_URL = "https://nodejs.org/dist"

NODEJS_DIR = BASE_DIR / "nodejs"
EXE_PATH = BASE_DIR / "nodelect.exe"
APP_SHIMS_DIR = BASE_DIR / "shims"
GITHUB_REPO = "davidram99/nodelect"
RELEASES_API_URL = f"https://api.github.com/repos/{GITHUB_REPO}/releases/latest"
INSTALL_SCRIPT_URL = f"https://raw.githubusercontent.com/{GITHUB_REPO}/main/install.ps1"
