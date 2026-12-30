#!/usr/bin/env python3
"""Guarda el diseño de Atolon en un archivo para compartir, o aplica uno.

Uso: design.py export ARCHIVO | import ARCHIVO | undo

El archivo lleva el tema y las medidas, nunca apps, imágenes, monitores ni otros
datos de la persona. Como puede venir de cualquiera, solo se toma lo que figura en
SETTINGS y TOKENS, con esos valores. Antes de aplicarlo se guarda el diseño actual,
para poder volver.
"""
import json
import os
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
DIR = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "atolon"
CONFIG = Path(os.environ.get("ATOLON_CONFIG") or DIR / "config.json")
BACKUP = DIR / "design.previous.json"
LIMIT = 200_000


class Failure(Exception):
    pass


# --- Valores aceptados --------------------------------------------------------

def one(*values):
    return lambda v: isinstance(v, (str, int)) and not isinstance(v, bool) and v in values


def flag(v):
    return isinstance(v, bool)


def number(low, high):
    return lambda v: isinstance(v, (int, float)) and not isinstance(v, bool) and low <= v <= high


def whole(low, high, auto=False):
    """Con auto, 0 deja que Atolon calcule la medida."""
    return lambda v: number(low, high)(v) and v == int(v) or auto and v == 0 and not isinstance(v, bool)


def text(pattern):
    return lambda v: isinstance(v, str) and re.fullmatch(pattern, v) is not None


def some(*values):
    return lambda v: isinstance(v, list) and all(isinstance(i, str) and i in values for i in v) and len(set(v)) == len(v)


COLOR = text(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})")
# "wallpaper" es el color del fondo de quien lo usa, no una imagen; "plasma", el de su Plasma.
CHOSEN = text(r"(#[0-9a-fA-F]{6}|wallpaper|plasma)?")
NAME = text(r"[A-Za-z0-9_-]{1,40}")
MODULES = some("launcher", "search", "tasks", "tray", "clipboard", "keyboard", "battery", "status", "clock")
DRAWER = some("clipboard", "battery", "keyboard")
SETTINGS = {
    "accent": CHOSEN,
    "color": CHOSEN,
    "scroll": {"speed": number(0.5, 3)},
    "bar": {
        "mode": one("pill", "islands", "full"), "position": one("bottom", "top", "left", "right"),
        "autohide": flag, "attention": flag, "hideDelay": whole(100, 2000), "length": number(0, 1), "thickness": whole(36, 72),
        "itemSize": whole(22, 68, True), "iconSize": whole(14, 48, True), "glyphSize": whole(12, 32, True),
        "fontSize": whole(8, 20, True), "spacing": whole(0, 16), "margin": whole(0, 32),
        "start": MODULES, "center": MODULES, "end": MODULES, "showDesktop": flag,
    },
    "tasks": {"previews": flag, "badges": flag, "progress": flag},
    "clock": {"time": text(r"[^\n]{0,40}"), "date": text(r"[^\n]{0,40}")},
    "menu": {
        # Un ícono propio es un archivo de esa computadora.
        "icon": text(r"atolon|symbol:\w{1,60}"), "width": whole(480, 1200), "height": whole(420, 1100),
        "columns": whole(3, 12), "recentRows": whole(0, 3), "view": one("grid", "list"),
    },
    "tray": {"modules": DRAWER},
    "battery": {"view": one("icon", "levels")},
    "tiles": {"gap": whole(0, 32)},
    "quick": {"tiles": some("wifi", "bluetooth", "airplane", "nightlight", "dnd", "power"), "brightness": flag, "media": flag},
    "notifications": {"position": one("bottom-right", "bottom-left", "top-right", "top-left"), "maxPopups": whole(1, 8), "panel": one("side", "top"), "panelStyle": one("separate", "joined")},
}
TOKENS = {
    **{key: COLOR for key in ("background", "surface", "surfaceHover", "surfacePressed", "border", "text", "textMuted", "accent", "attention", "popup")},
    "radius": whole(0, 28), "radiusSmall": whole(0, 20), "borderWidth": whole(0, 4), "spacing": whole(0, 12), "padding": whole(0, 16),
    "fontFamily": text(r"[^\n/<>]{1,80}"), "fontSize": whole(10, 16), "blur": flag, "animation": whole(0, 500),
    "indicator": one("dot", "line"), "tint": number(0, 0.4),
}


def clean(rules, data):
    """Lo que tiene un valor aceptado; el resto se ignora."""
    kept = {}
    for key, rule in rules.items():
        if not isinstance(data, dict) or key not in data:
            continue
        if isinstance(rule, dict):
            inside = clean(rule, data[key])
            if inside:
                kept[key] = inside
        elif rule(data[key]):
            kept[key] = data[key]
    return kept


def one_place(settings):
    """Un módulo va en un solo lugar de la barra, y los tres lugares van juntos."""
    bar = settings.get("bar", {})
    places = [bar[key] for key in ("start", "center", "end") if key in bar]
    every = [module for place in places for module in place]
    if len(places) < 3 or len(set(every)) < len(every) or not every:
        for key in ("start", "center", "end"):
            bar.pop(key, None)


# --- Archivos -----------------------------------------------------------------

def read(path):
    try:
        with open(path, "rb") as file:
            body = file.read(LIMIT + 1)
        data = json.loads(body) if len(body) <= LIMIT else None
    except (ValueError, RecursionError):
        data = None
    if not isinstance(data, dict):
        raise Failure("El archivo no es un diseño de Atolon")
    return data


def write(path, data):
    """Atolon vigila estos archivos: se escriben sin reemplazarlos ni vaciarlos."""
    path.parent.mkdir(parents=True, exist_ok=True)
    body = (json.dumps(data, indent=4, ensure_ascii=False) + "\n").encode()
    with open(os.open(path, os.O_RDWR | os.O_CREAT, 0o644), "r+b") as file:
        file.write(body)
        file.truncate()


def theme_file(name):
    return DIR / "themes" / f"{name}.json"


def bundled(name):
    return (ROOT / "themes" / f"{name}.json").is_file()


def tokens(name):
    """Los ajustes propios sobre un tema, o el tema entero si es de la persona."""
    return read(theme_file(name)) if theme_file(name).is_file() else None


def merge(config, settings):
    for key, value in settings.items():
        if isinstance(value, dict):
            if not isinstance(config.get(key), dict):
                config[key] = {}
            merge(config[key], value)
        else:
            config[key] = value


# --- Acciones -----------------------------------------------------------------

def export(path):
    config = read(CONFIG)
    name = config.get("theme")
    if not NAME(name):
        name = "atolon"
    design = {"atolon": 1, "theme": name, "tokens": clean(TOKENS, tokens(name) or {}), "settings": clean(SETTINGS, config)}
    path = Path(path)
    write(path if path.suffix else path.with_suffix(".json"), design)


def apply(path):
    design = read(path)
    name, settings = design.get("theme"), clean(SETTINGS, design.get("settings"))
    one_place(settings)
    if design.get("atolon") != 1 or not NAME(name):
        raise Failure("El archivo no es un diseño de Atolon")
    own = clean(TOKENS, design.get("tokens"))
    if not bundled(name) and not own:
        raise Failure("El diseño usa un tema que no trae")
    config = read(CONFIG)
    write(BACKUP, {"theme": config.get("theme"), "settings": clean({**SETTINGS, "menu": {**SETTINGS["menu"], "icon": text(".*")}}, config), "file": name, "tokens": tokens(name)})
    if own or theme_file(name).is_file():
        write(theme_file(name), own)
    merge(config, settings)
    config["theme"] = name
    write(CONFIG, config)


def undo():
    if not BACKUP.is_file():
        raise Failure("No hay un diseño anterior guardado")
    before, config = read(BACKUP), read(CONFIG)
    if before["tokens"] is not None or bundled(before["file"]):
        write(theme_file(before["file"]), before["tokens"] or {})
    merge(config, before["settings"])
    config["theme"] = before["theme"] or "atolon"
    write(CONFIG, config)
    if before["tokens"] is None and not bundled(before["file"]):
        theme_file(before["file"]).unlink(missing_ok=True)
    BACKUP.unlink()


def main(args):
    actions = {("export", 2): export, ("import", 2): apply, ("undo", 1): undo}
    action = actions.get((args[0] if args else "", len(args)))
    if not action:
        print(__doc__, file=sys.stderr)
        return 2
    try:
        action(*args[1:])
    except Failure as problem:
        print(problem, file=sys.stderr)
        return 1
    except OSError as problem:
        print(f"No se pudo usar el archivo: {problem.strerror}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
