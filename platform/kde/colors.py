#!/usr/bin/env python3
"""Lleva los colores de Atolon a las apps y ventanas de Plasma.

Uso: colors.py on|update|start COLORES | off | plasma

COLORES es un JSON con los colores del tema. on guarda el esquema actual y aplica
el de Atolon; update lo pone al día si sigue en uso; off devuelve el anterior.
start es on la primera vez y update después, para no volver a encender lo que se apagó.
plasma deja en plasma.json los colores elegidos en Plasma, sin cambiar nada.
Plasma se encarga de pasar los colores a las apps GTK.
"""
import configparser
import fcntl
import json
import os
import re
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config")
DATA = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
STATE = CONFIG / "atolon/colors.json"
NAME = "Atolon"
SCHEME = DATA / f"color-schemes/{NAME}.colors"
# El color de acento propio de Plasma teñiría el esquema: se guarda y se quita.
ACCENT = ["AccentColor", "accentColorFromWallpaper"]


class Failure(Exception):
    pass


def run(*args):
    done = subprocess.run(args, capture_output=True, text=True, timeout=30)
    if done.returncode:
        raise Failure(f"{args[0]}: {(done.stderr or done.stdout).strip()}")
    return done.stdout.strip()


def read(key):
    return run("kreadconfig6", "--file", "kdeglobals", "--group", "General", "--key", key)


def store(key, value):
    # Sin valor, quita la clave.
    run("kwriteconfig6", "--file", "kdeglobals", "--group", "General", "--key", key, *([value] if value else ["--delete", ""]))


def state(**changes):
    current = {"active": False, "busy": False, "error": "", "previous": None}
    try:
        current.update(json.loads(STATE.read_text()))
    except (OSError, ValueError):
        pass
    current.update(changes)
    STATE.parent.mkdir(parents=True, exist_ok=True)
    # Atolon lo vigila: se escribe sin reemplazar el archivo.
    STATE.write_text(json.dumps(current, indent=4) + "\n")
    return current


# --- Esquema ----------------------------------------------------------------

def parse(text):
    """Color de Qt (#RRGGBB o #AARRGGBB) como (rojo, verde, azul, opacidad)."""
    digits = text.lstrip("#")
    if len(digits) == 6:
        digits = "ff" + digits
    if len(digits) != 8:
        raise Failure(f"Color no válido: {text}")
    alpha, red, green, blue = bytes.fromhex(digits)
    return red, green, blue, alpha / 255


def mix(base, other, amount):
    return tuple(round(b + (o - b) * amount) for b, o in zip(base[:3], other[:3]))


def over(base, color):
    return mix(base, color, color[3])


def light(color):
    return (color[0] * 0.299 + color[1] * 0.587 + color[2] * 0.114) / 255 > 0.55


def scheme(tokens):
    raw = {key: parse(value) for key, value in tokens.items()}
    # Las ventanas son opacas: se usa el color de los paneles sin transparencia.
    window, title = raw["popup"][:3], raw["background"][:3]
    text = over(window, raw["text"])
    muted = over(window, raw["textMuted"])
    accent, on_accent = raw["accent"][:3], raw["accentText"][:3]
    dark = not light(window)
    view = mix(window, (0, 0, 0), 0.18) if dark else mix(window, (255, 255, 255), 0.6)
    button = mix(window, text, 0.09)
    status = {
        "Negative": (240, 128, 128) if dark else (190, 40, 50),
        "Neutral": raw["attention"][:3],
        "Positive": (130, 205, 140) if dark else (30, 125, 60),
        "Visited": mix(accent, muted, 0.45),
    }

    def rgb(color):
        return ",".join(map(str, color))

    def group(name, normal, alternate, selected=False):
        front = on_accent if selected else text
        colors = {
            "BackgroundAlternate": alternate, "BackgroundNormal": normal,
            "DecorationFocus": accent, "DecorationHover": accent,
            "ForegroundActive": front if selected else accent,
            "ForegroundInactive": mix(accent, on_accent, 0.75) if selected else muted,
            "ForegroundLink": front if selected else accent,
            "ForegroundNormal": front,
            **{"Foreground" + key: front if selected else value for key, value in status.items()},
        }
        return f"[Colors:{name}]\n" + "".join(f"{key}={rgb(colors[key])}\n" for key in sorted(colors)) + "\n"

    return f"""[ColorEffects:Disabled]
Color={rgb(window)}
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color={rgb(muted)}
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0

""" + "".join([
        group("Button", button, mix(window, accent, 0.35)),
        group("Complementary", title, window),
        group("Header", title, window),
        group("Selection", accent, mix(accent, window, 0.3), selected=True),
        group("Tooltip", window, view),
        group("View", view, mix(view, text, 0.03)),
        group("Window", window, mix(window, text, 0.04)),
    ]) + f"""[General]
ColorScheme={NAME}
Name={NAME}
shadeSortColumn=true

[KDE]
contrast=4

[WM]
activeBackground={rgb(title)}
activeBlend={rgb(text)}
activeForeground={rgb(text)}
inactiveBackground={rgb(title)}
inactiveBlend={rgb(muted)}
inactiveForeground={rgb(muted)}
"""


def select(name):
    # Plasma ignora el pedido si el esquema ya tiene ese nombre, aunque haya cambiado.
    if read("ColorScheme") == name:
        store("ColorScheme", "")
    run("plasma-apply-colorscheme", name)
    if read("ColorScheme") != name:
        raise Failure(f"Plasma no aplicó el esquema: {name}")


def write_scheme(text):
    SCHEME.parent.mkdir(parents=True, exist_ok=True)
    SCHEME.write_text(text)


# --- Acciones ---------------------------------------------------------------

def on(tokens):
    text = scheme(tokens)
    current = read("ColorScheme")
    if current != NAME:
        state(previous={"scheme": current, **{key: read(key) for key in ACCENT}})
    try:
        for key in ACCENT:
            store(key, "")
        write_scheme(text)
        select(NAME)
    except Exception:
        off()
        raise
    state(active=True)


def update(tokens):
    if not state()["active"]:
        return
    if read("ColorScheme") != NAME:
        # Se eligió otro esquema desde Plasma: se respeta.
        state(active=False, previous=None)
        SCHEME.unlink(missing_ok=True)
        return
    text = scheme(tokens)
    if not SCHEME.exists() or SCHEME.read_text() != text:
        write_scheme(text)
        select(NAME)


def off():
    previous = state()["previous"]
    if previous:
        for key in ACCENT:
            store(key, previous.get(key, ""))
        if read("ColorScheme") in (NAME, ""):
            try:
                select(previous["scheme"] or "BreezeLight")
            except Failure:
                # El esquema anterior ya no está instalado.
                select("BreezeDark")
    state(active=False, previous=None)
    SCHEME.unlink(missing_ok=True)


# --- Los de Plasma ------------------------------------------------------------

def scheme_file(name):
    dirs = [DATA, *(Path(d) for d in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") if d)]
    return next((path for path in (d / f"color-schemes/{name}.colors" for d in dirs) if path.is_file()), None)


def to_hex(text):
    """Color de KDE (r,g,b o #RRGGBB) como #rrggbb; vacío si no lo es."""
    found = re.fullmatch(r"\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*(,.*)?", text or "")
    if found:
        values = [int(v) for v in found.groups()[:3]]
        return "#%02x%02x%02x" % tuple(values) if max(values) < 256 else ""
    found = re.fullmatch(r"\s*#(?:[0-9a-fA-F]{2})?([0-9a-fA-F]{6})\s*", text or "")
    return "#" + found[1].lower() if found else ""


def plasma():
    """Los colores elegidos en Plasma: los que había antes de Atolon, o los de ahora si
    las apps no siguen a Atolon. Vacíos si no se pueden saber."""
    # Sin state(), que reescribe el archivo y avisaría de un cambio que no hubo.
    try:
        previous = json.loads(STATE.read_text()).get("previous")
    except (OSError, ValueError):
        previous = None
    chosen = previous or {"scheme": read("ColorScheme"), "AccentColor": read("AccentColor")}
    found = {"accent": "", "color": "", "dark": True}
    name = chosen.get("scheme") or "BreezeLight"
    path = None if name == NAME or "/" in name else scheme_file(name)
    if path:
        parser = configparser.RawConfigParser(strict=False, interpolation=None)
        try:
            parser.read_string(path.read_text(errors="replace"))
        except configparser.Error:
            return found
        color = lambda group, key: to_hex(parser.get(group, key, fallback=""))
        ink = color("Colors:Window", "ForegroundNormal")
        found["color"] = color("Colors:Window", "BackgroundNormal")
        found["accent"] = color("Colors:Selection", "BackgroundNormal")
        found["dark"] = not ink or light(parse(ink))
    found["accent"] = to_hex(chosen.get("AccentColor")) or found["accent"]
    return found


def main(args):
    if args == ["plasma"]:
        STATE.parent.mkdir(parents=True, exist_ok=True)
        with open(STATE.with_suffix(".lock"), "w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            found = plasma()
        text = json.dumps(found, indent=4) + "\n"
        target = STATE.with_name("plasma.json")
        if not target.exists() or target.read_text() != text:
            target.write_text(text)
        return 0
    if len(args) == 2 and args[0] in ("on", "update", "start"):
        action = lambda: {"on": on, "update": update}[args[0]](json.loads(args[1]))
    elif args == ["off"]:
        action = off
    else:
        print(__doc__, file=sys.stderr)
        return 2
    STATE.parent.mkdir(parents=True, exist_ok=True)
    # De a uno: la barra y la configuración pueden pedir cambios a la vez.
    with open(STATE.with_suffix(".lock"), "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if args[0] == "start":
            args = ["update" if STATE.exists() else "on", *args[1:]]
        if args[0] != "update":
            state(busy=True, error="")
        try:
            action()
        except Exception as problem:
            state(busy=False, error=str(problem) or type(problem).__name__)
            print(problem, file=sys.stderr)
            return 1
        if args[0] != "update" or state()["error"]:
            state(busy=False, error="")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
