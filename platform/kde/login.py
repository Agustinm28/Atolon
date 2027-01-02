#!/usr/bin/env python3
"""Instala el inicio de sesión de Atolon en SDDM, o vuelve al tema anterior.

Uso: login.py on|check|preview|splash DATOS | off | splash-off

DATOS es el mismo JSON que usa lock.py. SDDM corre con otro usuario y antes de
entrar, así que todo lo que necesita se copia a su carpeta de temas: eso pide la
contraseña de administrador. El tema anterior sigue instalado y configurado; el de
Atolon se elige con un archivo aparte, y al borrarlo vuelve el otro.

Si el sistema usa otro programa para entrar, como el de Plasma, que no admite temas,
on instala SDDM y lo deja elegido desde el próximo arranque. El otro no se quita: off
lo vuelve a elegir. La sesión abierta no se toca.

La pantalla de SDDM usa además la configuración de monitores de la sesión: si la
resolución o la frecuencia cambiaran al entrar, el monitor quedaría en negro.

splash pone el mismo fondo en la pantalla de carga de Plasma, que sigue a la de
SDDM. Es solo de este usuario y no pide contraseña.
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
from plugin import CACHE, system  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
STATE = CONFIG / "atolon/login.json"
# ATOLON_LOGIN_ROOT: otra raíz, para las pruebas.
BASE = Path(os.environ.get("ATOLON_LOGIN_ROOT") or "/")
THEME = BASE / "usr/share/sddm/themes/atolon"
CONF = BASE / "etc/sddm.conf.d/zz-atolon.conf"
MAIN = BASE / "etc/sddm.conf"
MANAGER = BASE / "etc/systemd/system/display-manager.service"
SDDM = "sddm.service"
GREETER = "sddm-greeter-qt6"
OUTPUTS = CONFIG / "kwinoutputconfig.json"
SPLASH_ID = "org.atolon.splash"
SPLASH = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "plasma/look-and-feel" / SPLASH_ID
SPLASHRC = CONFIG / "ksplashrc"
SHARED = ["LockView.qml", "PasswordSync.qml", "qmldir"]

# Lo único que corre como administrador. Va escrito acá, y no en un archivo que
# otro programa pueda cambiar antes de que se use. $1: raíz; $2: archivos listos.
# $3: de dónde instalar SDDM, o vacío si ya está.
PACKAGE = r"""
set -eu
case "$3" in
    arch) pacman -S --needed --noconfirm sddm;;
    fedora) dnf -y install sddm;;
esac || exit 4
"""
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
outputs="$themes/atolon/outputs.json"
home=$(getent passwd sddm | cut -d: -f6)
if [ -f "$outputs" ] && [ -n "$home" ] && [ -d "$1$home" ]; then
    # Con el usuario de SDDM, que es el dueño de esa carpeta.
    as=; [ "$(id -u)" != 0 ] || as="runuser -u sddm --"
    $as /bin/sh -c '
        umask 077
        mkdir -p "$1"
        file="$1/kwinoutputconfig.json"
        if [ -f "$file" ] && [ ! -e "$file.atolon" ]; then cp "$file" "$file.atolon"; fi
        cp "$2" "$file.new" && mv "$file.new" "$file"
    ' sh "$1$home/.config" "$outputs" || true
fi
"""
# Lo último: si algo falla antes, se sigue entrando como siempre. $4: el que se usaba,
# que queda anotado para volver. Sin otra indicación, SDDM abre X11: acá usa KWin.
USE = r"""
setup="$1/etc/sddm.conf.d/zz-atolon-setup.conf"
rm -f "$setup"
{
    printf '# Atolon: %s\n' "$4"
    grep -qsE '^[[:space:]]*DisplayServer[[:space:]]*=' "$1/etc/sddm.conf" "$1"/etc/sddm.conf.d/*.conf "$1"/usr/lib/sddm/sddm.conf.d/*.conf || printf '%s\n' \
        '[General]' 'DisplayServer=wayland' 'GreeterEnvironment=QT_WAYLAND_SHELL_INTEGRATION=layer-shell' \
        '[Wayland]' 'CompositorCommand=kwin_wayland --drm --no-lockscreen --no-global-shortcuts --locale1'
} > "$setup.new"
mv "$setup.new" "$setup"
systemctl enable --force sddm.service || { rm -f "$setup" "$1/etc/sddm.conf.d/zz-atolon.conf"; exit 5; }
"""
REMOVE = r"""
set -eu
setup="$1/etc/sddm.conf.d/zz-atolon-setup.conf"
if [ -f "$setup" ]; then
    was=$(sed -n 's/^# Atolon: \([A-Za-z0-9@_.-]*\.service\)$/\1/p' "$setup")
    # Si el anterior ya no está, sigue SDDM con su tema: nunca queda el equipo sin inicio de sesión.
    if [ "$(basename "$(readlink "$1/etc/systemd/system/display-manager.service")")" != sddm.service ]; then rm -f "$setup"
    elif [ -n "$was" ] && systemctl enable --force "$was"; then rm -f "$setup"; fi
fi
rm -f "$1/etc/sddm.conf.d/zz-atolon.conf"
home=$(getent passwd sddm | cut -d: -f6)
if [ -f "$1/usr/share/sddm/themes/atolon/outputs.json" ] && [ -n "$home" ]; then
    as=; [ "$(id -u)" != 0 ] || as="runuser -u sddm --"
    $as /bin/sh -c '
        file="$1/kwinoutputconfig.json"
        if [ -f "$file.atolon" ]; then mv "$file.atolon" "$file"; else rm -f "$file"; fi
    ' sh "$1$home/.config" || true
fi
rm -rf "$1/usr/share/sddm/themes/atolon"
"""


def read_state():
    try:
        return json.loads(STATE.read_text())
    except (OSError, ValueError):
        return {}


def save(**changes):
    current = {"available": False, "installed": False, "system": "", "pending": False, "enabled": False, "stale": False, "splash": False, "busy": False, "error": "", **read_state(), **changes}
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
        CACHE.mkdir(parents=True, exist_ok=True)
        (CACHE / "login.log").write_text(done.stdout + done.stderr)
        if script.startswith(PACKAGE) and done.returncode in (4, 5):
            raise Failure("No se pudo instalar SDDM. Actualizá el sistema y probá de nuevo" if done.returncode == 4 else "No se pudo activar SDDM")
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
    if OUTPUTS.is_file() and outputs(OUTPUTS.read_text()):
        files["outputs.json"] = OUTPUTS
    result = {name: path.read_bytes() for name, path in files.items()}
    chosen = {key: data[key] for key in ("look", "clock", "options", "texts")}
    # Antes de entrar no hay música que mostrar.
    chosen["options"] = {**chosen["options"], "media": False}
    result["Settings.js"] = (".pragma library\nvar data = " + json.dumps({**chosen, "wallpaper": wallpaper, "fonts": fonts}, indent=1) + ";\n").encode()
    return result


def outputs(text):
    """De los monitores, lo que obliga a cambiar de modo; el resto varía con el uso."""
    try:
        parts = {part["name"]: part["data"] for part in json.loads(text)}
        keys = ("connectorName", "edidIdentifier", "mode", "scale", "transform", "highDynamicRange", "wideColorGamut")
        return [{key: output.get(key) for key in keys} for output in parts["outputs"]], parts.get("setups")
    except (ValueError, KeyError, TypeError, AttributeError):
        return None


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


def manager():
    """El servicio elegido para iniciar sesión; el que está corriendo puede ser otro."""
    if MANAGER.is_symlink():
        return os.path.basename(os.readlink(MANAGER))
    return systemctl("show", "--property=Id", "--value", "display-manager.service")


def systemctl(*args):
    return subprocess.run(["systemctl", *args], capture_output=True, text=True, timeout=10).stdout.strip()


def available():
    return manager() == SDDM and bool(shutil.which(GREETER)) and bool(shutil.which("pkexec"))


def installed():
    return CONF.exists() and THEME.is_dir()


def check(data):
    enabled = installed()
    stale = False
    if enabled:
        wanted, found = content(data), {f.name: f.read_bytes() for f in THEME.iterdir() if f.is_file()}
        screens = [outputs(files.pop("outputs.json", b"")) for files in (wanted, found)]
        stale = wanted != found or screens[0] != screens[1]
    splash = splashing()
    if splash:
        write_splash(data)
    usable = available()
    save(available=usable, installed=bool(shutil.which(GREETER)), system=system(build=False),
         pending=enabled and usable and systemctl("is-active", SDDM) != "active", enabled=enabled, stale=stale, splash=splash, busy=False)


def overridden():
    """/etc/sddm.conf se lee al final y le gana a los demás archivos."""
    reader = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        reader.read(MAIN)
    except configparser.Error:
        return False
    return reader.get("Theme", "Current", fallback="").strip() not in ("", "atolon")


def on(data):
    script, extra = INSTALL, []
    if not available():
        kind = "" if shutil.which(GREETER) else system(build=False)
        if not kind and not shutil.which(GREETER):
            raise Failure("En este sistema hay que instalarlo a mano")
        script, extra = PACKAGE + INSTALL + USE, [kind, manager()]
    if overridden():
        raise Failure("Otro tema está elegido en /etc/sddm.conf")
    with runtime() as folder:
        admin(script, str(stage(Path(folder) / "theme", data)), *extra)
    check(data)


def off(_=None):
    if (CONF.exists() or THEME.exists()) and not admin(REMOVE):
        save(busy=False)
        return
    save(available=available(), enabled=False, stale=False, pending=False, busy=False)


def splash_keys():
    """Lo que el usuario tiene elegido en su archivo; None si no está."""
    reader = configparser.ConfigParser(interpolation=None, strict=False)
    reader.optionxform = str
    try:
        reader.read(SPLASHRC)
    except configparser.Error:
        pass
    return {key: reader.get("KSplash", key, fallback=None) for key in ("Engine", "Theme")}


def set_splash_keys(keys):
    for key, value in keys.items():
        subprocess.run(["kwriteconfig6", "--file", str(SPLASHRC), "--group", "KSplash", "--key", key,
                        *(["--delete"] if value is None else [value])], check=True, capture_output=True, timeout=10)


def splashing():
    return splash_keys() == {"Engine": "KSplashQML", "Theme": SPLASH_ID} and SPLASH.is_dir()


def write_splash(data):
    wallpaper = (image(data["wallpaper"]) if data.get("wallpaper") else "") or desktop_wallpaper()
    chosen = {"wallpaper": wallpaper, "blur": data["options"]["blur"], "accent": data["look"]["accent"]}
    about = {"KPackageStructure": "Plasma/LookAndFeel", "KPlugin": {"Id": SPLASH_ID, "Name": "Atolon", "License": "GPL-3.0"}}
    files = {
        "metadata.json": json.dumps(about, indent=4) + "\n",
        "contents/splash/Splash.qml": (ROOT / "login/splash/Splash.qml").read_text(),
        "contents/splash/Settings.js": ".pragma library\nvar data = " + json.dumps(chosen, indent=1) + ";\n",
    }
    for name, text in files.items():
        path = SPLASH / name
        if not path.exists() or path.read_text() != text:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)


def splash(data):
    write_splash(data)
    if not splashing():
        save(splashWas=splash_keys())
        set_splash_keys({"Engine": "KSplashQML", "Theme": SPLASH_ID})
    check(data)


def splash_off():
    # Si se eligió otra desde Plasma, se respeta.
    if splash_keys()["Theme"] == SPLASH_ID:
        set_splash_keys(read_state().get("splashWas") or {"Engine": None, "Theme": None})
    shutil.rmtree(SPLASH, ignore_errors=True)
    save(splash=False, busy=False)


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
    actions = {"on": on, "check": check, "preview": preview, "splash": splash}
    if args not in (["off"], ["splash-off"]) and not (len(args) == 2 and args[0] in actions):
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
        if args[0].startswith("splash"):
            save(error="")
        if args[0] == "off":
            off()
        elif args[0] == "splash-off":
            splash_off()
        else:
            actions[args[0]](json.loads(args[1]))
    except Exception as problem:
        save(busy=False, error=str(problem) or type(problem).__name__)
        print(problem, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
