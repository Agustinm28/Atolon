#!/usr/bin/env python3
"""Pone la pantalla de bloqueo de Atolon en Plasma, o devuelve la suya.

Uso: lock.py on|update|preview DATOS | off | status

DATOS es el JSON con el aspecto y las opciones. Plasma sigue bloqueando y
comprobando la contraseña: solo cambia lo que se ve. El paquete se elige con una
variable que recibe KWin, que es quien abre el bloqueo; el escritorio sigue con el
suyo. Si el paquete falta o falla, Plasma usa el que trae.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
from colors import CONFIG, DATA, Failure, run  # noqa: E402
import live  # noqa: E402

NAME = "org.atolon.lock"
SOURCE = Path(__file__).resolve().parents[2] / "lock"
SHELLS = DATA / "plasma/shells"
STATE = CONFIG / "atolon/lock.json"
KWIN = "plasma-kwin_wayland.service"
DROPIN = CONFIG / f"systemd/user/{KWIN}.d/atolon-lock.conf"
GREETERS = ["/usr/lib/kscreenlocker_greet", "/usr/libexec/kscreenlocker_greet", "/usr/lib64/libexec/kscreenlocker_greet"]
IMAGES = {".png", ".jpg", ".jpeg", ".webp", ".avif", ".jxl"}


def read_state():
    try:
        return json.loads(STATE.read_text())
    except (OSError, ValueError):
        return {}


def save(**changes):
    current = {"enabled": False, "pending": False, "error": "", **read_state(), **changes}
    text = json.dumps(current, indent=4) + "\n"
    if not STATE.exists() or STATE.read_text() != text:
        STATE.parent.mkdir(parents=True, exist_ok=True)
        # Atolon lo vigila: se escribe sin reemplazar el archivo.
        STATE.write_text(text)


# --- Fondo ------------------------------------------------------------------

def image(path):
    """La imagen de un fondo de Plasma, que puede ser una carpeta con varias."""
    path = Path(re.sub(r"^file://", "", path))
    if path.is_dir():
        found = [f for f in (path / "contents/images").glob("*") if f.suffix.lower() in IMAGES]
        path = max(found, key=lambda f: f.stat().st_size, default=path)
    return str(path) if path.is_file() else ""


def desktop_wallpaper():
    """El fondo del escritorio; vacío si no es una imagen fija.

    Con uno animado, la última imagen que se usó."""
    try:
        reply = run("busctl", "--user", "--json=short", "call", "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "wallpaper", "u", "0")
        values = json.loads(reply)["data"][0]
    except (Failure, OSError, ValueError, LookupError, subprocess.TimeoutExpired):
        return ""
    if values.get("wallpaperPlugin", {}).get("data") == live.PLUGIN:
        return image(live.still())
    if values.get("wallpaperPlugin", {}).get("data") not in ("org.kde.image", "org.kde.slideshow"):
        return ""
    return image(str(values.get("Image", {}).get("data", "")))


# --- Paquete ----------------------------------------------------------------

def content(data):
    """Archivos del paquete, listos para comparar o escribir."""
    chosen = image(data["wallpaper"]) if data.get("wallpaper") else ""
    data = {**data, "wallpaper": chosen or desktop_wallpaper()}
    files = {f"contents/lockscreen/{f.name}": f.read_bytes() for f in SOURCE.iterdir() if f.is_file()}
    files["contents/lockscreen/Settings.js"] = (".pragma library\nvar data = " + json.dumps(data, indent=1) + ";\n").encode()
    files["metadata.json"] = json.dumps({
        "KPackageStructure": "Plasma/Shell",
        "KPlugin": {"Id": NAME, "Name": "Atolon", "License": "GPL-3.0"},
        "X-Plasma-APIVersion": "2",
    }, indent=1).encode()
    return files


def build(shells, data):
    """Escribe el paquete entero aparte y lo cambia de una vez."""
    target, files = shells / NAME, content(data)
    current = {str(f.relative_to(target)): f.read_bytes() for f in target.rglob("*") if f.is_file()} if target.is_dir() else {}
    if current == files:
        return
    shells.mkdir(parents=True, exist_ok=True)
    fresh = Path(tempfile.mkdtemp(prefix=".atolon-", dir=shells))
    try:
        fresh.chmod(0o755)
        for name, body in files.items():
            (fresh / name).parent.mkdir(parents=True, exist_ok=True)
            (fresh / name).write_bytes(body)
        old = shells / f".atolon-old-{os.getpid()}"
        if target.exists():
            target.rename(old)
        fresh.rename(target)
        shutil.rmtree(old, ignore_errors=True)
    finally:
        shutil.rmtree(fresh, ignore_errors=True)


# --- Acciones ---------------------------------------------------------------

def show(prop):
    done = subprocess.run(["systemctl", "--user", "show", KWIN, "--property=" + prop, "--value", "--timestamp=unix"], capture_output=True, text=True, timeout=10)
    return done.stdout.strip()


def pending():
    """Indica si falta volver a entrar para que KWin reciba la variable."""
    session = show("InvocationID")
    started = show("ExecMainStartTimestamp").lstrip("@")
    if session and started.isdigit() and DROPIN.exists() and DROPIN.stat().st_mtime < int(started):
        save(session=session)
    return not session or read_state().get("session") != session


def on(data):
    build(SHELLS, data)
    text = f"[Service]\nEnvironment=PLASMA_DEFAULT_SHELL={NAME}\n"
    if not DROPIN.exists() or DROPIN.read_text() != text:
        DROPIN.parent.mkdir(parents=True, exist_ok=True)
        DROPIN.write_text(text)
        run("systemctl", "--user", "daemon-reload")
    save(enabled=True, pending=pending(), error="")


def update(data):
    if read_state().get("enabled"):
        on(data)


def off():
    shutil.rmtree(SHELLS / NAME, ignore_errors=True)
    if DROPIN.exists():
        DROPIN.unlink()
        try:
            DROPIN.parent.rmdir()
        except OSError:
            pass
        run("systemctl", "--user", "daemon-reload")
    save(enabled=False, pending=False, error="")


def preview(data):
    """La muestra unos segundos en modo de prueba: no bloquea la sesión."""
    greeter = next((g for g in GREETERS if os.path.exists(g)), None)
    if not greeter:
        raise Failure("No se encontró el bloqueo de Plasma")
    with tempfile.TemporaryDirectory(prefix="atolon-lock-", dir=os.environ.get("XDG_RUNTIME_DIR")) as folder:
        build(Path(folder) / "plasma/shells", data)
        dirs = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
        # Va primero; la copia instalada, si hay, es de este mismo diseño.
        env = {**os.environ, "XDG_DATA_DIRS": f"{folder}:{dirs}"}
        greet = subprocess.Popen([greeter, "--testing", "--shell", NAME], env=env)
        try:
            greet.wait(timeout=float(data.get("seconds") or 15))
        except subprocess.TimeoutExpired:
            greet.terminate()
            try:
                greet.wait(timeout=2)
            except subprocess.TimeoutExpired:
                greet.kill()


def main(args):
    if args == ["status"]:
        print(json.dumps(read_state(), indent=4))
        return 0
    actions = {"on": on, "update": update, "preview": preview}
    try:
        if args == ["off"]:
            off()
        elif len(args) == 2 and args[0] in actions:
            actions[args[0]](json.loads(args[1]))
        else:
            print(__doc__, file=sys.stderr)
            return 2
    except Exception as problem:
        save(error=str(problem) or type(problem).__name__)
        print(problem, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
