#!/usr/bin/env python3
"""Aspecto de las apps y del escritorio de Plasma.

Uso: look.py on|update|start ESTILO [PARTE…] | off [PARTE…] | info
     look.py adopt ESTILO PARTE
     look.py icons|cursor|cursorsize|font|fontsize|mono|wallpaper VALOR
     look.py picture

ESTILO es un JSON con las medidas del tema: family, radius, radiusSmall, opacity,
accent y dark. PARTE es fonts, icons, shape, header u opacity; sin partes, todas las disponibles.
on guarda lo que había y aplica el estilo; update lo pone al día en las partes
encendidas; start es on la primera vez y update después, para no volver a encender
lo que se apagó; off devuelve lo anterior. adopt pone en uso Darkly o Klassy, los que
esa parte necesite, y la enciende; off sin partes también devuelve los que había. info describe lo que se puede elegir
y picture, la imagen de fondo: nada si no es una fija, error si Plasma no responde.
"""
import fcntl
import hashlib
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import icons  # noqa: E402
from colors import CONFIG, DATA, HOME, Failure, light, parse, run  # noqa: E402
from lock import image  # noqa: E402
import live  # noqa: E402
import styles  # noqa: E402

STATE = CONFIG / "atolon/look.json"
PARTS = ["fonts", "icons", "shape", "header", "opacity"]
# Valor que está escrito pero vacío, distinto de uno que falta.
EMPTY = "<empty>"
# De fábrica, Klassy pinta el contorno de la ventana con el color del botón bajo el puntero.
OUTLINE = ("klassy/klassyrc", "WindowOutlineStyle", "ColorizeWindowOutlineWithButton", "false")
# Cómo se pone en uso cada uno.
ADOPT = {"darkly": [("kdeglobals", "KDE", "widgetStyle", "Darkly")],
         "klassy": [("kwinrc", "org.kde.kdecoration2", "library", "org.kde.klassy"), ("kwinrc", "org.kde.kdecoration2", "theme", "Klassy"), OUTLINE]}
OWN_ICONS = DATA / "icons" / icons.NAME
ICON_DIRS = [HOME / ".icons", DATA / "icons", Path("/usr/share/icons")]
WALLPAPER_DIRS = [DATA / "wallpapers", Path("/usr/share/wallpapers")]
# Los de Atolon. Al elegir uno se copia a la carpeta del usuario: así sigue
# puesto aunque Atolon se desinstale o cambie de lugar.
OWN_WALLPAPERS = [Path(__file__).resolve().parents[2] / "assets/wallpapers" / f"atolon-{name}.jpg" for name in ("lagoon", "ribbons", "dunes", "aurora", "shore", "night", "forest", "graphite", "mist", "abyss", "grove", "oled")]
IMAGES = {".png", ".jpg", ".jpeg", ".webp", ".avif", ".jxl"}
# Los que usa Plasma cuando no hay nada elegido.
TAIL = ",-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
FONTS = {("General", "font"): 10, ("General", "menuFont"): 10, ("General", "toolBarFont"): 10,
         ("General", "smallestReadableFont"): 8, ("WM", "activeFont"): 10}


def get(file, group, key):
    return run("kreadconfig6", "--file", file, "--group", group, "--key", key)


def put(file, group, key, value):
    if value == EMPTY:
        run("kwriteconfig6", "--notify", "--file", file, "--group", group, "--key", key, "")
        return
    # Sin valor, quita la clave y vuelve el de fábrica.
    run("kwriteconfig6", "--notify", "--file", file, "--group", group, "--key", key, *([str(value)] if value != "" else ["--delete", ""]))


def emit(path, signal, *args):
    run("gdbus", "emit", "--session", "--object-path", path, "--signal", signal, *map(str, args))


def state(**changes):
    current = {"busy": False, "error": "", "dark": True, **{part: False for part in PARTS}, "previous": {}, "applied": {}}
    try:
        current.update(json.loads(STATE.read_text()))
    except (OSError, ValueError):
        pass
    if changes:
        current.update(changes)
        # Atolon lo vigila: se escribe sin reemplazar el archivo.
        STATE.write_text(json.dumps(current, indent=4) + "\n")
    return current


# --- Qué cambia cada parte ----------------------------------------------------

def darkly():
    return get("kdeglobals", "KDE", "widgetStyle").lower() == "darkly"


def klassy():
    return get("kwinrc", "org.kde.kdecoration2", "library") == "org.kde.klassy"


def available():
    style = darkly()
    return {"fonts": True, "icons": True, "shape": style or klassy(), "header": klassy(), "opacity": style}


def adopt(names):
    """Pone en uso los que están instalados y guarda los que había."""
    was = state().get("styles", {})
    for name in names:
        if {"darkly": darkly, "klassy": klassy}[name]():
            continue
        was[name] = [[f, g, k, get(f, g, k)] for f, g, k, _ in ADOPT[name]]
        # Se anota antes de escribir: si algo falla, off lo puede deshacer.
        state(styles=was)
        for item in ADOPT[name]:
            put(*item)
        announce(name)


def give_back():
    """Devuelve los que había, salvo que se haya elegido otro mientras tanto."""
    was = state().get("styles", {})
    for name, items in was.items():
        if {"darkly": darkly, "klassy": klassy}[name]():
            for item in items:
                put(*item)
            announce(name)
    # Si se vuelve a encender todo, se usan de nuevo.
    if was:
        state(styles={}, returned=list(was))


def announce(name):
    if name == "darkly":
        emit("/KGlobalSettings", "org.kde.KGlobalSettings.notifyChange", 2, 0)
    else:
        emit("/KWin", "org.kde.KWin.reloadConfig")


def font(group, key):
    """Tipografía en uso como [familia, tamaño, resto]."""
    value = get("kdeglobals", group, key) or f"Noto Sans,{FONTS[group, key]}{TAIL}"
    return value.split(",", 2)


def put_font(group, key, parts):
    value = ",".join(parts)
    put("kdeglobals", group, key, "" if value == f"Noto Sans,{FONTS[group, key]}{TAIL}" else value)


def has_font(family):
    # Los guiones, comas y dos puntos son parte de la sintaxis de fontconfig.
    return bool(run("fc-list", re.sub(r"([-,:\\])", r"\\\1", family), "family"))


def installed(name):
    return any((base / name / "index.theme").exists() for base in ICON_DIRS)


def variant(name, dark):
    """La versión clara u oscura del mismo tema de íconos, si existe."""
    base = re.sub(r"[-_](dark|light)$", "", name, flags=re.I)
    options = [base + "-Dark", base + "-dark", base + "_dark"] if dark else [base + "-Light", base + "-light", base + "_light", base]
    return next((option for option in options if installed(option)), name)


def header():
    """Barra de título: liviana, con el fondo de los botones solo bajo el puntero."""
    rc, kwin = "klassy/klassyrc", "org.kde.kdecoration2"
    saved = {item[2]: item[3] for item in state()["previous"].get("header", [])}

    def buttons(key, usual):
        # Se conserva de qué lado están; salen el ícono de la app y los menos usados.
        now = saved.get(key, current("header", "kwinrc", kwin, key)) or usual
        return "".join(b for b in now.replace(EMPTY, "") if b not in "MSH") or EMPTY

    return [("kwinrc", kwin, "ButtonsOnLeft", buttons("ButtonsOnLeft", "MS")),
            ("kwinrc", kwin, "ButtonsOnRight", buttons("ButtonsOnRight", "HIAX")),
            (rc, "Windeco", "ButtonIconStyle", "CairnCentered"),
            (rc, "Windeco", "BoldButtonIcons", "Fine"),
            (rc, "Windeco", "ButtonShape", "SmallRoundedSquare"),
            (rc, "Windeco", "BoldTitle", "false"),
            (rc, "Windeco", "DrawTitleBarSeparator", "false"),
            OUTLINE,
            (rc, "ButtonSizing", "ScaleBackgroundPercent", "130"),
            (rc, "ButtonSizing", "ButtonCornerRadius", "Custom"),
            (rc, "ButtonSizing", "ButtonCustomCornerRadius", "7"),
            *((rc, "ButtonBehaviour", f"Show{which}BackgroundNormally{when}", "false") for which in ("", "Close") for when in ("Active", "Inactive"))]


def entries(part, style):
    """Valores que lleva una parte: (archivo, grupo, clave, valor)."""
    if part == "fonts":
        return [("kdeglobals", group, key, style["family"]) for group, key in FONTS]
    if part == "icons":
        return [("kdeglobals", "Icons", "Theme", icons.NAME)]
    if part == "shape":
        # Las ventanas y los botones de las apps son más compactos que los paneles.
        window, button = min(24, round(style["radius"] * 0.7)), round(style["radiusSmall"] * 0.7)
        return ([("klassy/klassyrc", "Windeco", "WindowCornerRadius", str(window))] if klassy() else []) \
            + ([("darklyrc", "Common", "CornerRadius", str(button))] if darkly() else [])
    if part == "header":
        return header()
    return [("darklyrc", "Style", key, str(style["opacity"])) for key in
            ("DolphinSidebarOpacity", "MenuBarOpacity", "MenuOpacity", "TabBarOpacity", "ToolBarOpacity")]


def base_icons():
    """El tema de íconos elegido, sobre el que van los de Atolon."""
    saved = state()["previous"].get("icons") if state()["icons"] else None
    name = saved[0][3] if saved else get("kdeglobals", "Icons", "Theme")
    return name if name and name != icons.NAME else "breeze"


def draw_icons(style):
    if state()["dark"] != style["dark"]:
        state(dark=style["dark"])
    accent = "#" + style["accent"][-6:]
    return icons.build(OWN_ICONS, variant(base_icons(), style["dark"]), accent, light(parse(accent)))


def current(part, file, group, key):
    if part == "fonts":
        return font(group, key)[0]
    value = get(file, group, key)
    if part == "header" and not value and run("kreadconfig6", "--file", file, "--group", group, "--key", key, "--default", "?") != "?":
        return EMPTY
    return value


def write(part, items):
    for file, group, key, value in items:
        if part == "fonts":
            put_font(group, key, [value or "Noto Sans", *font(group, key)[1:]])
        elif part == "icons":
            use_icons(value)
        else:
            put(file, group, key, value)


def refresh(parts):
    """Avisa a las apps abiertas."""
    if "icons" in parts:
        # El nombre del tema no cambia: sin este aviso seguirían los dibujos viejos.
        for group in range(6):
            emit("/KIconLoader", "org.kde.KIconLoader.iconChanged", group)
        # Las ventanas abiertas recién se redibujan con los avisos de colores y de texto.
        emit("/KGlobalSettings", "org.kde.KGlobalSettings.notifyChange", 0, 0)
        # Le avisa a la barra, que tampoco los redibuja sola.
        state(redrawn=state().get("redrawn", 0) + 1)
    if {"icons", "fonts"} & set(parts):
        emit("/KDEPlatformTheme", "org.kde.KDEPlatformTheme.refreshFonts")
    if {"shape", "opacity"} & set(parts):
        emit("/DarklyStyle", "org.kde.Darkly.Style.reparseConfiguration")
    if {"shape", "fonts", "header"} & set(parts):
        # Klassy guarda los botones ya armados: hay que avisarle antes de recargar.
        emit("/KlassyDecoration", "org.kde.Klassy.Style.updateDecorationColorCache")
        emit("/KWin", "org.kde.KWin.reloadConfig")


def use_icons(name):
    if not name or not installed(name):
        raise Failure(f"No está instalado: {name}")
    if get("kdeglobals", "Icons", "Theme") == name:
        return
    tool = Path("/usr/lib/plasma-changeicons")
    if tool.exists():
        run(str(tool), name)
    else:
        put("kdeglobals", "Icons", "Theme", name)


# --- Acciones -----------------------------------------------------------------

def on(style, parts):
    if not parts and state().get("returned"):
        adopt([name for name in state()["returned"] if styles.present(name)])
        state(returned=[])
    can = available()
    # Al encender todo, lo que este equipo no puede seguir se saltea.
    can_font = has_font(style["family"])
    for part in parts or [p for p in PARTS if can[p] and (p != "fonts" or can_font)]:
        if not can[part]:
            raise Failure("Las apps no usan Darkly ni Klassy")
        now = state()
        if part == "fonts" and not can_font:
            raise Failure(f"No está instalado: {style['family']}")
        items = entries(part, style)
        if not now[part]:
            before = [[f, g, k, current(part, f, g, k)] for f, g, k, _ in items]
            now["previous"][part] = before
        # Se anota antes de escribir: si algo falla, off lo puede deshacer.
        now["applied"][part] = items
        state(previous=now["previous"], applied=now["applied"], **{part: True})
        if part == "icons":
            draw_icons(style)
        write(part, items)
        refresh([part])


def forget(part):
    now = state()
    now["previous"].pop(part, None)
    now["applied"].pop(part, None)
    state(previous=now["previous"], applied=now["applied"], **{part: False})
    if part == "icons":
        shutil.rmtree(OWN_ICONS, ignore_errors=True)


def update(style, _):
    # Una parte agregada en una versión nueva se enciende si ya se seguían las demás.
    seen = json.loads(STATE.read_text()) if STATE.exists() else {}
    can = available()
    fresh = [part for part in PARTS if can[part] and part not in seen]
    if fresh and all(seen.get(part) for part in PARTS if can[part] and part not in fresh):
        on(style, fresh)
    for part in PARTS:
        now = state()
        if not now[part]:
            continue
        last = [tuple(item) for item in now["applied"].get(part, [])]
        if any(current(part, f, g, k) != value for f, g, k, value in last):
            # Se cambió desde Plasma u otra app: se respeta.
            forget(part)
            continue
        items = entries(part, style)
        drawn = part == "icons" and draw_icons(style)
        if drawn and items == last:
            refresh([part])
        if items != last:
            now["applied"][part] = items
            # Un ajuste nuevo de esta parte también tiene que poder volver atrás.
            known = {tuple(item[:3]) for item in now["previous"].get(part, [])}
            now["previous"].setdefault(part, []).extend([f, g, k, current(part, f, g, k)] for f, g, k, _ in items if (f, g, k) not in known)
            state(applied=now["applied"], previous=now["previous"])
            write(part, items)
            refresh([part])


def off(parts):
    for part in parts or PARTS:
        now = state()
        if not now[part]:
            continue
        applied = {tuple(item[:3]): item[3] for item in now["applied"].get(part, [])}
        # Lo que se cambió por fuera mientras tanto queda como está.
        back = [item for item in now["previous"].get(part, [])
                if current(part, *item[:3]) == applied.get(tuple(item[:3]), item[3])]
        if part == "icons":
            back = [item for item in back if installed(item[3])]
        write(part, back)
        refresh([part])
        forget(part)
    if not parts:
        give_back()


def choose(what, value):
    now = state()
    if what == "icons":
        if now["icons"] and installed(value):
            # Pasa a ser la base; los de Atolon se rehacen encima.
            index = OWN_ICONS / "index.theme"
            text = index.read_text()
            now["previous"]["icons"] = [["kdeglobals", "Icons", "Theme", value]]
            state(previous=now["previous"])
            index.write_text(re.sub(r"^Inherits=[^,]*", f"Inherits={variant(value, now['dark'])}", text, flags=re.M))
            refresh(["icons"])
        else:
            use_icons(value)
    elif what in ("cursor", "cursorsize"):
        if what == "cursor" and not any((base / value / "cursors").is_dir() for base in ICON_DIRS):
            raise Failure(f"No está instalado: {value}")
        # plasma-apply-cursortheme no cambia el tamaño si el tema es el mismo.
        put("kcminputrc", "Mouse", *(("cursorTheme", value) if what == "cursor" else ("cursorSize", int(value))))
        emit("/KGlobalSettings", "org.kde.KGlobalSettings.notifyChange", 5, 0)
    elif what in ("font", "mono"):
        if not has_font(value):
            raise Failure(f"No está instalado: {value}")
        if what == "font":
            forget("fonts")
            write("fonts", [("kdeglobals", group, key, value) for group, key in FONTS])
        else:
            old = (get("kdeglobals", "General", "fixed") or f"Hack,10{TAIL}").split(",", 1)
            put("kdeglobals", "General", "fixed", f"{value},{old[1]}")
        refresh(["fonts"])
    elif what == "fontsize":
        size = max(6, min(24, int(value)))
        for group, key in FONTS:
            family, _, rest = font(group, key)
            put_font(group, key, [family, str(size - 2 if key == "smallestReadableFont" else size), rest])
        refresh(["fonts"])
    elif what == "wallpaper":
        if not Path(value).exists():
            raise Failure(f"No existe el archivo: {value}")
        if Path(value) in OWN_WALLPAPERS:
            copy = own_copy(Path(value))
            copy.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(value, copy)
            value = str(copy)
        run("plasma-apply-wallpaperimage", value)


# --- Qué se puede elegir --------------------------------------------------------

def themes():
    found, cursors = {}, {}
    for base in ICON_DIRS:
        for index in sorted(base.glob("*/index.theme")):
            text = index.read_text(errors="replace")
            name = index.parent.name
            if name == icons.NAME:
                continue
            title = re.search(r"^Name=(.+)$", text, re.M)
            item = {"value": name, "text": title[1].strip() if title else name}
            if (index.parent / "cursors").is_dir():
                cursors.setdefault(name, item)
            if re.search(r"^Directories=.", text, re.M) and not re.search(r"^Hidden=true", text, re.M | re.I) and "[" in text[1:] \
                    and any(index.parent.glob("*/")) and not (index.parent / "cursors").is_dir():
                found.setdefault(name, item)

    def ordered(items):
        # Dos temas pueden mostrar el mismo nombre: se aclara con la carpeta.
        titles = [item["text"] for item in items.values()]
        for item in items.values():
            if titles.count(item["text"]) > 1:
                item["text"] += f" ({item['value']})"
        return sorted(items.values(), key=lambda item: item["text"].lower())
    return ordered(found), ordered(cursors)


def thumbnail(path):
    name = hashlib.md5(path.as_uri().encode()).hexdigest() + ".png"
    cache = [HOME / ".cache/thumbnails" / size / name for size in ("x-large", "large")]
    return str(next((file for file in cache if file.exists()), path))


def own_copy(path):
    return DATA / "wallpapers" / path.name


def wallpapers():
    own = [p for p in OWN_WALLPAPERS if p.exists()]
    copies = {own_copy(p) for p in own}
    found = [{"value": str(own_copy(p) if own_copy(p).exists() else p), "preview": str(p), "own": True} for p in own]
    for base in WALLPAPER_DIRS:
        if not base.is_dir():
            continue
        for path in sorted(base.iterdir(), key=lambda p: p.name.lower()):
            if (path / "contents/images").is_dir():
                images = [p for p in (path / "contents/images").iterdir() if p.suffix.lower() in IMAGES]
                shot = next(iter(path.glob("contents/screenshot.*")), None) or min(images, key=lambda p: p.stat().st_size, default=None)
                if shot:
                    found.append({"value": str(path), "preview": thumbnail(shot)})
            else:
                files = [path] if path.is_file() else sorted(path.iterdir(), key=lambda p: p.name.lower()) if path.is_dir() else []
                found += [{"value": str(p), "preview": thumbnail(p)} for p in files if p.suffix.lower() in IMAGES and p not in copies]
    return found


def desktop():
    """El fondo de la primera pantalla, como lo describe Plasma."""
    text = run("busctl", "--user", "--json=short", "--auto-start=no", "call", "org.kde.plasmashell", "/PlasmaShell",
               "org.kde.PlasmaShell", "wallpaper", "u", "0")
    return json.loads(text)["data"][0]


def picture():
    data = desktop()
    if data["wallpaperPlugin"]["data"] == live.PLUGIN:
        item = live.project(Path(live.folder(data.get("WallpaperSource", {}).get("data") or "")))
        return item["preview"] if item else ""
    # Una presentación no dice qué imagen está mostrando.
    if data["wallpaperPlugin"]["data"] != "org.kde.image":
        return ""
    return image(data.get("Image", {}).get("data", ""))


def wallpaper():
    """Ruta del fondo; vacía si no es una imagen y None si Plasma no responde."""
    try:
        return desktop().get("Image", {}).get("data", "").removeprefix("file://").rstrip("/")
    except (Failure, KeyError, ValueError, IndexError):
        return None


def info():
    found, cursors = themes()
    following = state()["icons"]
    paper = wallpaper()
    return {
        "available": available(),
        # Qué falta instalar para cada parte y si se puede hacer desde acá.
        "missing": {part: [styles.STYLES[name][0] for name in styles.missing(part)] for part in styles.NEEDS},
        "system": styles.Styles().status(),
        "icons": found, "icon": base_icons() if following else get("kdeglobals", "Icons", "Theme") or "breeze",
        "cursors": cursors, "cursor": get("kcminputrc", "Mouse", "cursorTheme") or "breeze_cursors",
        "cursorSize": int(get("kcminputrc", "Mouse", "cursorSize") or 24),
        "font": font("General", "font")[0], "fontSize": round(float(font("General", "font")[1])),
        "mono": (get("kdeglobals", "General", "fixed") or "Hack").split(",")[0],
        "wallpaper": paper or "", "desktop": paper is not None, "wallpapers": wallpapers(),
    }


def main(args):
    known = lambda parts: all(part in PARTS for part in parts)
    if args == ["info"]:
        print(json.dumps(info()))
        return 0
    if args == ["picture"]:
        try:
            print(picture())
        except (Failure, OSError, LookupError, ValueError, subprocess.TimeoutExpired) as problem:
            print(problem, file=sys.stderr)
            return 1
        return 0
    if len(args) >= 2 and args[0] in ("on", "update", "start") and known(args[2:]):
        action = lambda: {"on": on, "update": update}[args[0]](json.loads(args[1]), args[2:])
    elif len(args) == 3 and args[0] == "adopt" and args[2] in styles.NEEDS:
        def action():
            style = json.loads(args[1])
            if styles.missing(args[2]):
                raise Failure(f"No está instalado: {', '.join(styles.STYLES[name][0] for name in styles.missing(args[2]))}")
            adopt(styles.NEEDS[args[2]])
            on(style, [args[2]])
            # Las partes que ya se seguían también pueden usar lo nuevo.
            update(style, [])
    elif args and args[0] == "off" and known(args[1:]):
        action = lambda: off(args[1:])
    elif len(args) == 2 and args[0] in ("icons", "cursor", "cursorsize", "font", "fontsize", "mono", "wallpaper"):
        action = lambda: choose(*args)
    else:
        print(__doc__, file=sys.stderr)
        return 2
    STATE.parent.mkdir(parents=True, exist_ok=True)
    # De a uno: la barra y la configuración pueden pedir cambios a la vez.
    with open(STATE.with_suffix(".lock"), "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if args[0] == "start":
            args = ["update" if STATE.exists() else "on", *args[1:]]
        quiet = args[0] == "update"
        if not quiet:
            state(busy=True, error="")
        try:
            action()
        except (Failure, OSError, ValueError, KeyError, subprocess.TimeoutExpired) as problem:
            state(busy=False, error=str(problem) or type(problem).__name__)
            print(problem, file=sys.stderr)
            return 1
        if not quiet or state()["error"]:
            state(busy=False, error="")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
