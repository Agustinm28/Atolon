#!/usr/bin/env python3
"""Instala el inicio de sesión de Atolon en SDDM, o vuelve al tema anterior.

Uso: login.py on|check|preview DATOS | off

DATOS es el mismo JSON que usa lock.py. SDDM corre con otro usuario y antes de
entrar, así que todo lo que necesita se copia a su carpeta de temas: eso pide la
contraseña de administrador. El tema anterior sigue instalado y configurado; el de
Atolon se elige con un archivo aparte, y al borrarlo vuelve el otro.
"""
import configparser
import fcntl
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
from colors import CONFIG, Failure  # noqa: E402
from lock import desktop_wallpaper, image  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
STATE = CONFIG / "atolon/login.json"
# ATOLON_LOGIN_ROOT: otra raíz, para las pruebas.
BASE = Path(os.environ.get("ATOLON_LOGIN_ROOT") or "/")
THEME = BASE / "usr/share/sddm/themes/atolon"
CONF = BASE / "etc/sddm.conf.d/zz-atolon.conf"
MAIN = BASE / "etc/sddm.conf"
GREETER = "sddm-greeter-qt6"
SHARED = ["LockView.qml", "PasswordSync.qml", "qmldir"]

# Lo único que corre como administrador. Va escrito acá, y no en un archivo que
# otro programa pueda cambiar antes de que se use. $1: raíz; $2: archivos listos.
INSTALL = r"""
set -eu
umask 022
themes="$1/usr/share/sddm/themes"
new="$themes/.atolon-new"
rm -rf "$new"
cp -rP --no-preserve=mode,ownership "$2" "$new"
if [ -n "$(find "$new" ! -type f ! -type d)" ]; then rm -rf "$new"; exit 3; fi
find "$new" -type d -exec chmod 755 {} +
find "$new" -type f -exec chmod 644 {} +
rm -rf "$themes/atolon"
mv "$new" "$themes/atolon"
mkdir -p "$1/etc/sddm.conf.d"
printf '[Theme]\nCurrent=atolon\n' > "$1/etc/sddm.conf.d/zz-atolon.conf"
"""
REMOVE = r"""
set -eu
rm -f "$1/etc/sddm.conf.d/zz-atolon.conf"
rm -rf "$1/usr/share/sddm/themes/atolon"
"""


def read_state():
    try:
        return json.loads(STATE.read_text())
    except (OSError, ValueError):
        return {}


def save(**changes):
    current = {"available": False, "enabled": False, "stale": False, "busy": False, "error": "", **read_state(), **changes}
    text = json.dumps(current, indent=4) + "\n"
    if not STATE.exists() or STATE.read_text() != text:
        STATE.parent.mkdir(parents=True, exist_ok=True)
        # Atolon lo vigila: se escribe sin reemplazar el archivo.
        STATE.write_text(text)


def admin(script, *args):
    asks = [] if os.environ.get("ATOLON_LOGIN_ROOT") else ["pkexec"]
    done = subprocess.run([*asks, "/bin/sh", "-c", script, "sh", str(BASE).rstrip("/"), *args], capture_output=True, text=True)
    # 126: se cerró el pedido de contraseña.
    if done.returncode == 126 and asks:
        return False
    if done.returncode:
        raise Failure((done.stderr or done.stdout).strip() or "No se pudo obtener permiso de administrador")
    return True


# --- Archivos ---------------------------------------------------------------

def font(family):
    """Archivo de una fuente que solo tiene instalada el usuario."""
    done = subprocess.run(["fc-match", "-f", "%{family}\n%{file}", family], capture_output=True, text=True, timeout=10)
    names, _, path = done.stdout.partition("\n")
    path = Path(path)
    if family.lower() not in names.lower() or not path.is_file() or path.is_relative_to("/usr"):
        return None
    return path


def content(data):
    files = {f.name: f for f in (ROOT / "login").iterdir() if f.is_file()}
    files.update({name: ROOT / "lock" / name for name in SHARED})
    wallpaper = (image(data["wallpaper"]) if data.get("wallpaper") else "") or desktop_wallpaper()
    fonts = []
    if wallpaper:
        name = "background" + Path(wallpaper).suffix.lower()
        files[name], wallpaper = Path(wallpaper), name
    for family in (data["look"]["fontFamily"], "Material Symbols Rounded"):
        path = font(family)
        if path:
            fonts.append(f"font{len(fonts)}{path.suffix.lower()}")
            files[fonts[-1]] = path
    result = {name: path.read_bytes() for name, path in files.items()}
    chosen = {key: data[key] for key in ("look", "clock", "options", "texts")}
    # Antes de entrar no hay música que mostrar.
    chosen["options"] = {**chosen["options"], "media": False}
    result["Settings.js"] = (".pragma library\nvar data = " + json.dumps({**chosen, "wallpaper": wallpaper, "fonts": fonts}, indent=1) + ";\n").encode()
    return result


def stage(folder, data):
    folder.mkdir()
    for name, body in content(data).items():
        (folder / name).write_bytes(body)
    return folder


def runtime():
    return tempfile.TemporaryDirectory(prefix="atolon-login-", dir=os.environ.get("XDG_RUNTIME_DIR"))


# --- Acciones ---------------------------------------------------------------

def reserve():
    """Un cambio por vez. Se suelta solo al terminar, aunque el proceso muera."""
    held = open(STATE.parent / ".login.lock", "w")
    try:
        fcntl.flock(held, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        held.close()
        return None
    return held


def available():
    shown = subprocess.run(["systemctl", "show", "--property=Id", "--value", "display-manager.service"], capture_output=True, text=True, timeout=10)
    return shown.stdout.strip() == "sddm.service" and bool(shutil.which(GREETER)) and bool(shutil.which("pkexec"))


def installed():
    return CONF.exists() and THEME.is_dir()


def check(data):
    enabled = installed()
    stale = False
    if enabled:
        stale = content(data) != {f.name: f.read_bytes() for f in THEME.iterdir() if f.is_file()}
    save(available=available(), enabled=enabled, stale=stale, busy=False)


def overridden():
    """/etc/sddm.conf se lee al final y le gana a los demás archivos."""
    reader = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        reader.read(MAIN)
    except configparser.Error:
        return False
    return reader.get("Theme", "Current", fallback="").strip() not in ("", "atolon")


def on(data):
    if not available():
        raise Failure("El inicio de sesión de Atolon necesita SDDM")
    if overridden():
        raise Failure("Otro tema está elegido en /etc/sddm.conf")
    with runtime() as folder:
        admin(INSTALL, str(stage(Path(folder) / "theme", data)))
    check(data)


def off(_=None):
    if (CONF.exists() or THEME.exists()) and not admin(REMOVE):
        save(busy=False)
        return
    save(enabled=False, stale=False, busy=False)


def preview(data):
    """La muestra unos segundos en modo de prueba, sin iniciar ninguna sesión."""
    with runtime() as folder:
        theme = stage(Path(folder) / "theme", data)
        greeter = subprocess.Popen([GREETER, "--test-mode", "--theme", str(theme)])
        try:
            greeter.wait(timeout=float(data.get("seconds") or 15))
        except subprocess.TimeoutExpired:
            greeter.terminate()
            try:
                greeter.wait(timeout=2)
            except subprocess.TimeoutExpired:
                greeter.kill()


def main(args):
    actions = {"on": on, "check": check, "preview": preview}
    if args != ["off"] and not (len(args) == 2 and args[0] in actions):
        print(__doc__, file=sys.stderr)
        return 2
    if args[0] != "preview":
        STATE.parent.mkdir(parents=True, exist_ok=True)
        held = reserve()
        if held is None:
            return 0
    try:
        if args[0] in ("on", "off"):
            save(busy=True, error="")
        if args[0] == "off":
            off()
        else:
            actions[args[0]](json.loads(args[1]))
    except Exception as problem:
        save(busy=False, error=str(problem) or type(problem).__name__)
        print(problem, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
