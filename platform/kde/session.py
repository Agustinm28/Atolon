#!/usr/bin/env python3
"""Integra Atolon con la sesión de Plasma.

Uso: session.py status | replace | restore | autostart on|off | meta on|off
                | tiles on [TECLA NOMBRE] | tiles off | owner TECLA
                | register | unregister

replace quita los paneles de Plasma, los guarda y deja a Atolon en su lugar;
restore los devuelve. Los fondos y widgets del escritorio no se tocan.
register y unregister son para el instalador.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HOME = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config")
DATA = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
STORE = CONFIG / "atolon"
STATE = STORE / "session.json"
SAVED = STORE / "plasma-panels.json"
PREFS = Path(os.environ.get("ATOLON_CONFIG") or STORE / "config.json")
LAYOUT = CONFIG / "plasma-org.kde.plasma.desktop-appletsrc"
VIEWS = CONFIG / "plasmashellrc"
UNIT = CONFIG / "systemd/user/atolon.service"
PORTALS = CONFIG / "xdg-desktop-portal/kde-portals.conf"
APPS = DATA / "applications"
PLASMA = "plasma-plasmashell.service"
ATOLON = "atolon.service"

# Le da su nombre al proceso y ajusta la memoria.
LAUNCHER = ROOT / "bin/atolon"

PANEL_PLUGINS = {"org.kde.panel", "org.kde.plasma.private.systemtray"}
# Función del comando de Atolon, tecla de Qt, nombre de la tecla y descripción.
SHORTCUTS = [
    ("menu", 0x01000022, "Meta", "Menú de Atolon"),
    ("clipboard", 0x10000056, "Meta+V", "Portapapeles de Atolon"),
    ("tiles", 0x1000005A, "Meta+Z", "Acomodar ventanas con Atolon"),
]


class Failure(Exception):
    pass


def translated(text):
    """El mensaje en el idioma del sistema, para la terminal."""
    locale = next(filter(None, map(os.environ.get, ("LC_ALL", "LC_MESSAGES", "LANG"))), "")
    if locale.startswith("es"):
        return text
    texts = read_json(ROOT / f"i18n/{locale[:2]}.json", None) or read_json(ROOT / "i18n/en.json", {})
    start, colon, rest = text.partition(": ")
    return texts.get(text) or texts.get(start, start) + colon + rest


def run(*args, check=True):
    done = subprocess.run(args, capture_output=True, text=True, timeout=60)
    if check and done.returncode:
        raise Failure(f"{' '.join(args[:4])}: {(done.stderr or done.stdout).strip()}")
    return done


def systemctl(*args, check=True):
    return run("systemctl", "--user", *args, check=check)


def write(path, text):
    path = path.resolve()
    path.parent.mkdir(parents=True, exist_ok=True)
    if path in (STATE.resolve(), PREFS.resolve()):
        # Atolon los vigila: se escriben sin reemplazar el archivo.
        path.write_text(text)
        return
    temp = path.with_name(path.name + ".atolon-tmp")
    temp.write_text(text)
    if path.exists():
        shutil.copymode(path, temp)
    os.replace(temp, path)


def read_json(path, default):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return default


def state(**changes):
    current = {"panel": "plasma", "autostart": False, "meta": False, "busy": False, "error": ""}
    current.update(read_json(STATE, {}))
    current.update(changes)
    write(STATE, json.dumps(current, indent=4) + "\n")
    return current


# --- Paneles de Plasma ------------------------------------------------------

def groups(text):
    return re.split(r"(?m)^(?=\[)", text)


def containment(group):
    found = re.match(r"\[Containments\]\[(\d+)\]", group)
    return found[1] if found else None


def view(group):
    found = re.match(r"\[PlasmaViews\]\[Panel (\d+)\]", group)
    return found[1] if found else None


def split_panels(layout, views):
    """Separa los grupos de los paneles del resto de la configuración."""
    parts = groups(layout)
    ids = set()
    for part in parts:
        plugin = re.search(r"(?m)^plugin=(.*)$", part)
        if re.match(r"\[Containments\]\[\d+\]\n", part) and plugin and plugin[1] in PANEL_PLUGINS:
            ids.add(containment(part))
    vparts = groups(views)
    keep = "".join(p for p in parts if containment(p) not in ids)
    vkeep = "".join(p for p in vparts if view(p) not in ids)
    taken = {
        "layout": "".join(closed(p) for p in parts if containment(p) in ids),
        "views": "".join(closed(p) for p in vparts if view(p) in ids),
    }
    return keep, vkeep, taken, ids


def closed(text):
    return text.rstrip("\n") + "\n\n"


def join_panels(layout, views, saved):
    """Vuelve a agregar los paneles, renumerando los que ya estén ocupados."""
    used = {int(containment(p)) for p in groups(layout) if containment(p)}
    old = {int(containment(p)) for p in groups(saved["layout"]) if containment(p)}
    # Los applets comparten numeración con los contenedores.
    top = max([int(n) for n in re.findall(r"\]\[(\d+)\]", layout + saved["layout"])] or [0])
    panels, pviews = saved["layout"], saved["views"]
    for number in sorted(used & old):
        top += 1
        panels = re.sub(rf"(?m)^\[Containments\]\[{number}\]", f"[Containments][{top}]", panels)
        panels = re.sub(rf"(?m)^SystrayContainmentId={number}$", f"SystrayContainmentId={top}", panels)
        pviews = re.sub(rf"(?m)^\[PlasmaViews\]\[Panel {number}\]", f"[PlasmaViews][Panel {top}]", pviews)
    ids = {view(p) for p in groups(pviews) if view(p)}
    rest = "".join(p for p in groups(views) if view(p) not in ids)
    return closed(layout) + panels, closed(rest) + pviews


# --- Tecla Meta -------------------------------------------------------------

def accel(method, *args):
    address = os.environ.get("DBUS_SESSION_BUS_ADDRESS")
    done = run("busctl", *(["--address=" + address] if address else ["--user"]), "--json=short", "call",
               "org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel", method, *map(str, args))
    return json.loads(done.stdout)["data"] if done.stdout.strip() else None


def sequence(keys):
    return (list(keys) + [0, 0, 0, 0])[:4]


def set_keys(action, keys):
    flat = []
    for key in keys:
        flat += [4, *sequence(key)]
    accel("setForeignShortcutKeys", "asa(ai)", len(action), *action, len(keys), *flat)


def get_keys(action):
    return [k[0] for k in accel("shortcutKeys", "as", len(action), *action)[0]]


def shortcuts():
    """Las teclas en uso: la de las ventanas se puede elegir."""
    current = read_json(STATE, {})
    chosen = current.get("tilesKey"), current.get("tilesKeys")
    return [(name, *chosen, title) if name == "tiles" and all(chosen) else (name, key, text, title)
            for name, key, text, title in SHORTCUTS]


def owners(key):
    """Acciones que tienen esa tecla: [acción, su nombre, componente, su nombre, …]."""
    return accel("globalShortcutsByKey", "(ai)(i)", 4, key, 0, 0, 0, 0)[0]


def assign(names, on):
    """Toma o devuelve las teclas de esas funciones."""
    current = read_json(STATE, {})
    # Quién tenía cada tecla, para devolvérsela.
    previous = current.get("metaWas", [])
    chosen = [(APPS / f"atolon-{name}.desktop", key, text, title) for name, key, text, title in shortcuts() if name in names]
    if not on:
        for entry, key, text, title in chosen:
            accel("doRegister", "as", 4, entry.name, "_launch", title, title)
            set_keys([entry.name, "_launch", title, title], [])
            accel("unregister", "ss", entry.name, "_launch")
            entry.unlink(missing_ok=True)
        run("kbuildsycoca6", check=False)
        # Las que Atolon sigue usando no se devuelven todavía.
        held = [sequence([key]) for name, key, *_ in shortcuts()
                if name not in names and current.get("tiles" if name == "tiles" else "meta")]
        released = [sequence([key]) for _, key, *_ in chosen]
        rest = []
        for old in previous:
            keys = [sequence(k) for k in old["keys"]]
            if any(k in released for k in keys):
                set_keys(old["action"], [k for k in keys if k not in held])
            if any(k in held for k in keys):
                rest.append(old)
        state(metaWas=rest)
        return

    for entry, key, text, title in chosen:
        name = entry.stem.removeprefix("atolon-")
        write(entry, f"""[Desktop Entry]
Type=Application
Name={title}
Exec=qs ipc -p {quoted(ROOT)} call atolon {name}
Icon={ROOT}/assets/atolon.svg
NoDisplay=true
X-KDE-Shortcuts={text}
""")
        for found in owners(key):
            # [acción, texto, componente, texto, contexto, texto, teclas, por defecto]
            action = [found[2], found[0], found[3], found[1]]
            if action[0] == entry.name:
                continue
            keys = get_keys(action)
            if not any(old["action"][:2] == action[:2] for old in previous):
                previous.append({"action": action, "keys": keys})
            set_keys(action, [k for k in keys if sequence(k) != sequence([key])])
    state(metaWas=previous)
    run("kbuildsycoca6", check=False)
    for entry, key, text, title in chosen:
        ours = [entry.name, "_launch", title, title]
        # KDE registra los accesos nuevos un momento después de crearlos.
        for _ in range(10):
            accel("doRegister", "as", 4, *ours)
            set_keys(ours, [[key]])
            time.sleep(0.3)
            if [sequence(k) for k in get_keys(ours)] == [sequence([key])]:
                break
        else:
            raise Failure(f"No se pudo asignar: {text}")


def meta(on):
    """Meta y Meta+V."""
    assign(["menu", "clipboard"], on)
    state(meta=on)


def tiles(on, key=None, keys=None):
    """Diseños de ventanas: Meta+Z u otra combinación."""
    if key and state().get("tiles"):
        # Devuelve la anterior antes de tomar la nueva.
        assign(["tiles"], False)
    if key:
        state(tiles=False, tilesKey=key, tilesKeys=keys)
    assign(["tiles"], on)
    state(tiles=on)


def owner(key):
    for found in owners(key):
        if found[2] == "atolon-tiles.desktop":
            continue
        return "atolon" if found[2].startswith("atolon-") else f"{found[1]} ({found[3]})"
    return ""


# --- Inicio con la sesión ---------------------------------------------------

def quoted(path):
    return '"' + str(path).replace("\\", "\\\\").replace('"', '\\"').replace("%", "%%") + '"'


def install():
    """Unidad de systemd y acceso a la configuración con ícono propio."""
    env = f"Environment={quoted('ATOLON_CONFIG=' + str(PREFS))}\n" if os.environ.get("ATOLON_CONFIG") else ""
    # KillMode: lo que se abrió desde la barra sigue abierto si esta se reinicia.
    write(UNIT, f"""[Unit]
Description=Atolon
PartOf=graphical-session.target
After=plasma-ksmserver.service
Before={PLASMA}

[Service]
{env}ExecStart={quoted(LAUNCHER)}
Restart=always
RestartSec=1
KillMode=process
Slice=session.slice

[Install]
WantedBy=plasma-core.target
""")
    write(APPS / "atolon-settings.desktop", f"""[Desktop Entry]
Type=Application
Name=Atolon settings
Name[es]=Configuración de Atolon
Comment=Themes, taskbar, menu and notifications
Comment[es]=Temas, barra, menú y notificaciones
Exec={'env ' + quoted('ATOLON_CONFIG=' + str(PREFS)) + ' ' if env else ''}{quoted(LAUNCHER)} settings
Icon={ROOT}/assets/atolon.svg
Categories=Settings;
""")
    systemctl("daemon-reload")


def foreign():
    """El lanzador de otra copia de Atolon, si es la que está en uso."""
    found = re.search(r'(?m)^ExecStart=(.*)$', UNIT.read_text()) if UNIT.exists() else None
    if not found or str(ROOT) + "/" in found[1].replace('"', "/"):
        return None
    used = any(systemctl(ask, ATOLON, check=False).stdout.strip() == yes
               for ask, yes in (("is-enabled", "enabled"), ("is-active", "active")))
    return found[1] if used else None


def register():
    other = foreign()
    if other:
        print(translated(f"Otra copia de Atolon está en uso y sigue a cargo de la sesión: {other}"))
        return
    install()
    if systemctl("is-active", ATOLON, check=False).stdout.strip() == "active":
        systemctl("restart", ATOLON)


def unregister():
    if foreign():
        return
    if SAVED.exists():
        restore()
    else:
        systemctl("stop", ATOLON, check=False)
        run("qs", "kill", "-p", str(ROOT), check=False)
        if state()["autostart"]:
            autostart(False)
        if state()["meta"]:
            meta(False)
        if state().get("tiles"):
            tiles(False)
    osd_back()
    if read_json(STORE / "lock.json", {}).get("enabled"):
        run(sys.executable, str(ROOT / "platform/kde/lock.py"), "off")
    if read_json(STORE / "login.json", {}).get("enabled"):
        run(sys.executable, str(ROOT / "platform/kde/login.py"), "off")
    if read_json(STORE / "login.json", {}).get("splash"):
        run(sys.executable, str(ROOT / "platform/kde/login.py"), "splash-off")
    if read_json(STORE / "colors.json", {}).get("active"):
        run(sys.executable, str(ROOT / "platform/kde/colors.py"), "off")
    if any(read_json(STORE / "look.json", {}).get(part) for part in ("fonts", "icons", "shape", "header", "opacity", "styles")):
        run(sys.executable, str(ROOT / "platform/kde/look.py"), "off")
    # Si se vuelve a instalar, empieza de nuevo con el estilo encendido.
    for name in ("colors.json", "look.json", "lock.json", "login.json", ".login.lock", "osd.json", "osd.lock"):
        (STORE / name).unlink(missing_ok=True)
    # autostart(False) deja la unidad para poder volver a activarla.
    UNIT.unlink(missing_ok=True)
    (APPS / "atolon-settings.desktop").unlink(missing_ok=True)
    systemctl("daemon-reload")


def autostart(on):
    if on:
        install()
        systemctl("enable", ATOLON)
    else:
        systemctl("disable", ATOLON, check=False)
    state(autostart=on)


# --- Reemplazo --------------------------------------------------------------

def notifications(on):
    prefs = read_json(PREFS, {})
    section = prefs.setdefault("notifications", {})
    was = bool(section.get("enabled", False))
    section["enabled"] = on
    write(PREFS, json.dumps(prefs, indent=4) + "\n")
    return was


def start_atolon():
    """Pasa la barra al servicio y confirma que sigue en pie."""
    run("qs", "kill", "-p", str(ROOT), check=False)
    time.sleep(0.5)
    systemctl("restart", ATOLON)
    for _ in range(6):
        time.sleep(0.5)
        if systemctl("is-active", ATOLON, check=False).stdout.strip() != "active":
            raise Failure("Atolon no pudo iniciarse; los paneles de Plasma no se tocaron")
    if run("qs", "ipc", "-p", str(ROOT), "show", check=False).returncode:
        raise Failure("Atolon no responde; los paneles de Plasma no se tocaron")


def replace():
    if SAVED.exists():
        raise Failure("Los paneles ya están reemplazados")
    if not split_panels(LAYOUT.read_text(), "")[3]:
        raise Failure("No hay paneles de Plasma para reemplazar")
    before = state()
    was = notifications(True)
    try:
        autostart(True)
        meta(True)
        tiles(True)
        start_atolon()
    except Exception:
        # Deshace lo hecho hasta acá: el escritorio queda como estaba.
        notifications(was)
        for undo in ((lambda: tiles(False)) if not before.get("tiles") else None,
                     (lambda: meta(False)) if not before["meta"] else None,
                     (lambda: autostart(False)) if not before["autostart"] else None):
            try:
                undo and undo()
            except Exception as problem:
                print(problem, file=sys.stderr)
        systemctl("stop", ATOLON, check=False)
        subprocess.Popen([str(LAUNCHER)], start_new_session=True,
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        raise

    portal = False
    source = Path("/usr/share/xdg-desktop-portal/kde-portals.conf")
    if not PORTALS.exists() and source.exists() and Path("/usr/share/xdg-desktop-portal/portals/gtk.portal").exists():
        # Plasma sin panel no atiende las notificaciones de las apps aisladas.
        write(PORTALS, re.sub(r"(?m)^(org\.freedesktop\.impl\.portal\.Notification)=.*$", r"\1=gtk", source.read_text()))
        portal = True

    # Plasma guarda al cerrarse: se edita con el proceso detenido.
    systemctl("stop", PLASMA)
    try:
        layout, views = LAYOUT.read_text(), VIEWS.read_text() if VIEWS.exists() else ""
        stamp = time.strftime("%Y%m%d-%H%M%S")
        for path in (LAYOUT, VIEWS):
            if path.exists():
                (STORE / "backup").mkdir(parents=True, exist_ok=True)
                shutil.copy2(path, STORE / "backup" / f"{path.name}.{stamp}")
        keep, vkeep, taken, _ = split_panels(layout, views)
        write(SAVED, json.dumps({**taken, "notifications": was, "portal": portal}, indent=1))
        write(LAYOUT, keep)
        write(VIEWS, vkeep)
    finally:
        systemctl("start", PLASMA)
    state(panel="atolon")


def restore():
    saved = read_json(SAVED, None)
    if not saved:
        raise Failure("No hay paneles guardados para restaurar")
    notifications(saved["notifications"])
    systemctl("stop", PLASMA)
    try:
        # Libera las notificaciones antes de que vuelva Plasma.
        systemctl("stop", ATOLON, check=False)
        run("qs", "kill", "-p", str(ROOT), check=False)
        layout, views = join_panels(LAYOUT.read_text(), VIEWS.read_text() if VIEWS.exists() else "", saved)
        write(LAYOUT, layout)
        write(VIEWS, views)
        SAVED.unlink()
    finally:
        systemctl("start", PLASMA)
    state(panel="plasma")
    if saved.get("portal"):
        PORTALS.unlink(missing_ok=True)
    autostart(False)
    meta(False)
    tiles(False)
    osd_back()


def osd_back():
    """Devuelve el aviso de volumen de Plasma: sin Atolon no habría ninguno."""
    if read_json(STORE / "osd.json", {}).get("active"):
        run(sys.executable, str(ROOT / "platform/kde/osd.py"), "off", check=False)


def main(args):
    if args == ["status"]:
        print(json.dumps(state(), indent=4))
        return 0
    actions = {("replace",): replace, ("restore",): restore,
               ("register",): register, ("unregister",): unregister,
               ("autostart", "on"): lambda: autostart(True), ("autostart", "off"): lambda: autostart(False),
               ("meta", "on"): lambda: meta(True), ("meta", "off"): lambda: meta(False),
               ("tiles", "on"): lambda: tiles(True), ("tiles", "off"): lambda: tiles(False)}
    if len(args) == 2 and args[0] == "owner" and args[1].isdigit():
        print(owner(int(args[1])))
        return 0
    action = actions.get(tuple(args))
    if len(args) == 4 and args[:2] == ["tiles", "on"] and args[2].isdigit() and args[3].isprintable():
        action = lambda: tiles(True, int(args[2]), args[3])
    if not action:
        print(__doc__, file=sys.stderr)
        return 2
    state(busy=True, error="")
    try:
        action()
    except Exception as problem:
        state(busy=False, error=str(problem) or type(problem).__name__)
        print(translated(str(problem)), file=sys.stderr)
        return 1
    state(busy=False)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
