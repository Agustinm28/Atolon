#!/usr/bin/env python3
"""Fondos animados de Wallpaper Engine en el escritorio de Plasma.

Uso: live.py info | paper | choose CARPETA
     live.py set OPCIÓN VALOR | own OPCIÓN VALOR | property NOMBRE VALOR | reset own|properties
     live.py filter NÚMERO true|false | favorite true|false | fit

Los muestra un plugin de Plasma que se instala aparte, wallpaper-engine-kde-plugin:
acá solo se listan los que bajó Steam y se le dice cuál usar. info describe lo que
hay; choose lo pone y espera un momento: si el escritorio se
cierra al cargarlo, vuelve el fondo que estaba. set cambia una opción del plugin. Con
--screen NÚMERO delante, solo en esa pantalla; si no, en todas. paper describe el fondo en uso con sus propias opciones: own cambia
las que reemplazan a las generales y property, las que definió su autor. Los valores van
en JSON y se guardan donde los guarda el plugin, para que las dos ventanas coincidan.
La resolución (Size) es de Atolon: fit deja cada pantalla con la copia que le toca.
"""
import base64
import fcntl
import json
import os
import re
import subprocess
import sys
import time
import uuid
from pathlib import Path
from urllib.parse import quote, unquote

sys.dont_write_bytecode = True
from colors import CONFIG, DATA, HOME, Failure, run  # noqa: E402
import plugin  # noqa: E402
import livecopies  # noqa: E402
import liveproperties  # noqa: E402

PLUGIN = "com.github.catsout.wallpaperEngineKde"
IMAGE = "org.kde.image"
PLUGIN_DIRS = [Path(base) / "plasma/wallpapers" / PLUGIN
               for base in (DATA, *(os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")) if base]
STEAM = [HOME / ".local/share/Steam", HOME / ".steam/steam",
         HOME / ".var/app/com.valvesoftware.Steam/.local/share/Steam", HOME / "snap/steam/common/.local/share/Steam"]
FOLDERS = ["workshop/content/431960", "common/wallpaper_engine/projects/myprojects", "common/wallpaper_engine/projects/defaultprojects"]
TYPES = {"scene", "video", "web"}
STATE = CONFIG / "atolon/live.json"
DESKTOP = CONFIG / "plasma-org.kde.plasma.desktop-appletsrc"
SHARED = CONFIG / "wekde/global.json"
SERVICE = "plasma-plasmashell.service"
SHELL = ["org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell"]
# Las opciones del plugin que cambia Atolon.
KEYS = ["WallpaperSource", "WallpaperWorkShopId", "FollowSteamUser"]
# Cuando el plugin usa un fondo para todas las pantallas, estas salen de su archivo compartido.
SHARED_KEYS = [*KEYS, "SpanScreens", "RandomizeWallpaper", "SwitchTimer", "NoRandomWhilePaused", "FilterStr", "SortMode"]
OWN = CONFIG / "wekde/wallpaper"
SHADERS = Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache") / "wescene-renderer"
# Las que se muestran en Atolon, con su tipo para Plasma y lo permitido.
OPTIONS = {
    "PauseMode": ("i", 0, 5), "PauseFilterByScreen": ("b",), "PauseOnBatPower": ("b",), "PauseBatPercent": ("i", 0, 100),
    "PauseOnGamemode": ("b",), "ResumeTime": ("i", 1, 60000), "DisplayMode": ("i", 0, 2), "SpanScreens": ("b",),
    "FollowSteamUser": ("s",), "RandomizeWallpaper": ("b",), "SwitchTimer": ("i", 1, 43200), "NoRandomWhilePaused": ("b",),
    "FilterStr": ("s",),
    "Speed": ("d", 0.1, 16), "MuteAudio": ("b",), "Volume": ("i", 0, 100), "MouseInput": ("b",),
    "VideoBackend": ("i", 0, 1), "MpvStats": ("b",), "MpvHwdec": ("s",),
    "Fps": ("i", 5, 60), "SceneCachePasses": ("b",), "ShareGpuContext": ("b",), "MirrorScene": ("b",),
}
# Las que reemplazan a las generales en un fondo.
OWN_OPTIONS = {"display_mode": ("i", 0, 2), "mute_audio": ("b",), "volume": ("i", 0, 100), "speed": ("d", 0.1, 16)}
# El plugin viene sin pausa y gastaría siempre, también cuando el fondo no se ve.
DEFAULTS = {"PauseMode": 4}
WATCH = 12


# --- Biblioteca de Steam --------------------------------------------------------

def libraries():
    found = {}
    for root in STEAM:
        found[root.resolve()] = None
        try:
            text = (root / "steamapps/libraryfolders.vdf").read_text(errors="replace")
        except OSError:
            continue
        for path in re.findall(r'"path"\s+"((?:[^"\\]|\\.)*)"', text):
            found[Path(re.sub(r"\\(.)", r"\1", path)).resolve()] = None
    return [path / "steamapps" for path in found if (path / "steamapps").is_dir()]


def inside(folder, name):
    """El archivo de un fondo, que lo escribió otra persona: no puede salir de su carpeta."""
    path = folder / name
    return path if name and path.resolve().is_relative_to(folder.resolve()) else None


def project(folder):
    try:
        data = json.loads((folder / "project.json").read_text(encoding="utf-8-sig"))
        kind, file = data["type"].lower(), data["file"]
        preview = inside(folder, data.get("preview") or "")
        if kind not in TYPES or not inside(folder, file):
            return None
        tags = data.get("tags")
        return {"value": str(folder), "title": str(data.get("title") or folder.name), "type": kind, "file": file,
                "tags": [tag for tag in tags if isinstance(tag, str)] if isinstance(tags, list) else [],
                "preview": str(preview) if preview and preview.is_file() else ""}
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        return None


def measured(item):
    """Con lo que ocupa y cuándo lo agregó o lo actualizó Steam, para ordenar."""
    size = added = 0
    try:
        added = int(Path(item["value"]).stat().st_mtime)
        size = sum(file.stat().st_size for file in Path(item["value"]).rglob("*") if file.is_file())
    except OSError:
        # Steam puede estar escribiéndolo.
        pass
    return {**item, "size": size, "added": added}


def wallpapers():
    found = [project(folder) for library in libraries() for name in FOLDERS if (library / name).is_dir()
             for folder in (library / name).iterdir() if folder.is_dir()]
    return sorted(map(measured, filter(None, found)), key=lambda item: item["title"].lower())


# --- Escritorio -----------------------------------------------------------------

def installed():
    return any((path / "metadata.json").is_file() for path in PLUGIN_DIRS)


def shell(method, *args):
    return run("busctl", "--user", "--json=short", "--auto-start=no", "call", *SHELL, method, *map(str, args))


def screens():
    """Lo que muestra cada pantalla, como lo describe Plasma."""
    found = []
    while len(found) < 16:
        values = json.loads(shell("wallpaper", "u", len(found)))["data"][0]
        if not values:
            break
        found.append({key: value.get("data") for key, value in values.items()})
    return found


def options(shown):
    """Lo elegido en las pantallas que usan el plugin; sin valor si no coinciden."""
    using = [values for values in shown if values.get("wallpaperPlugin") == PLUGIN]
    found = {}
    for key in OPTIONS:
        values = [screen.get(key) for screen in using]
        if key == "MuteAudio":
            # Suena en una sola pantalla: en todas a la vez haría eco.
            found[key] = not any(value is False for value in values) if values else None
        else:
            found[key] = values[0] if values and values.count(values[0]) == len(values) else None
    common = shared()
    if common.get("enabled") is True:
        found.update({key: common[key] for key in SHARED_KEYS if key in common and key in OPTIONS})
    return found


def valid(value, rule):
    """El valor con el tipo que espera el plugin."""
    kind, *limits = rule
    good = {"b": isinstance(value, bool), "s": isinstance(value, str)}.get(kind, isinstance(value, (int, float)) and not isinstance(value, bool))
    if not good or limits and not limits[0] <= value <= limits[1]:
        raise Failure("Valor no válido")
    return int(value) if kind == "i" else float(value) if kind == "d" else value


def parameters(chosen, number):
    """Las opciones, como las pide setWallpaper para una pantalla."""
    found = []
    for key, value in chosen.items():
        if key == "MuteAudio" and number:
            value = True
        found += [key, OPTIONS[key][0], json.dumps(value) if isinstance(value, bool) else value]
    return found


def engine():
    """Lo que Wallpaper Engine guarda de cada usuario, si está instalado."""
    found = {}
    for library in libraries():
        try:
            data = json.loads((library / "common/wallpaper_engine/config.json").read_text(encoding="utf-8-sig"))
            found.update({key: value["general"] for key, value in data.items()
                          if key.lower().startswith("steamuser") and isinstance(value, dict) and isinstance(value.get("general"), dict)})
        except (OSError, ValueError, AttributeError):
            continue
    return found


def filters(text, users):
    """Qué fondos entran en el cambio al azar. El plugin guarda un 0 o un 1 por cada
    filtro, en el orden de su propia lista: se lee de ahí, y detrás van las listas del usuario."""
    found = []
    for path in PLUGIN_DIRS:
        try:
            code = (path / "contents/ui/Common.qml").read_text()
        except OSError:
            continue
        found = [{"type": kind, "key": key, "text": title, "on": on == "1"} for title, kind, key, on in
                 re.findall(r'ListElement\s*{\s*text:\s*"([^"]*)";\s*type:\s*"([^"]*)";\s*key:\s*"([^"]*)";\s*def:\s*(\d)', code)]
        break
    lists = (users.get("steamuser") or {}).get("playlists")
    if found and isinstance(lists, list):
        found += [{"type": "playlist", "key": item["name"], "text": item["name"], "on": False} for item in lists if isinstance(item, dict) and isinstance(item.get("name"), str)]
    if len(text or "") >= len(found):
        for item, mark in zip(found, text or ""):
            item["on"] = mark != "0"
    return found


def favorites(screen):
    try:
        found = json.loads(base64.b64decode(screen.get("CustomConf") or ""))
        return found if isinstance(found, dict) else {}
    except ValueError:
        return {}


def source(screen):
    """El fondo de una pantalla; vacío si lo elige Wallpaper Engine."""
    common = shared()
    values = {**screen, **common} if common.get("enabled") is True else screen
    return "" if values.get("FollowSteamUser") else folder(values.get("WallpaperSource") or "")


def local(source):
    # Plasma acorta file:/// a file:/ al guardarlo.
    return Path(unquote(re.sub(r"^file:(//)?(?=/)|\+[a-z]+$", "", source)))


def folder(source):
    """La carpeta de un fondo, a partir de lo que guarda el plugin: su archivo y su tipo."""
    path = local(source)
    copied = livecopies.origin(path)
    if copied is not None:
        return copied
    return next((str(parent) for parent in path.parents if (parent / "project.json").is_file()), "")


def address(file, kind):
    return "file://" + "/".join(quote(part, safe="!~*'()") for part in str(file).split("/")) + f"+{kind}"


def outputs(count):
    """Nombre y tamaño de cada pantalla, en el orden en que las numera Plasma."""
    try:
        found = [o for o in json.loads(run("kscreen-doctor", "-j"))["outputs"] if o.get("enabled") and o.get("connected")]
        found.sort(key=lambda o: o.get("priority") or 99)
        result = []
        for output in found:
            size = (output["size"]["width"], output["size"]["height"])
            # Girada, 2 u 8, es más alta que ancha.
            result.append((output["name"], tuple(sorted(size)) if output.get("rotation") in (2, 8) else size))
        return result if len(result) == count else [("", None)] * count
    except (Failure, OSError, ValueError, LookupError, TypeError, subprocess.TimeoutExpired):
        return [("", None)] * count


def containments():
    """Las opciones de fondo de cada escritorio, por número, según el archivo de Plasma."""
    found, group = {}, []
    try:
        lines = DESKTOP.read_text(errors="replace").splitlines()
    except OSError:
        return found
    for line in lines:
        if line.startswith("["):
            group = re.findall(r"\[([^\]]*)\]", line)
        elif "=" in line and len(group) > 1 and group[0] == "Containments":
            key, value = line.split("=", 1)
            key, marks = re.fullmatch(r"(.*?)((?:\[\$\w+\])*)", key).groups()
            # Plasma guarda las rutas de la carpeta personal como $HOME/…
            if "e" in marks:
                value = re.sub(r"\$(\$|\{?(\w+)\}?)", lambda m: "$" if m[1] == "$" else os.environ.get(m[2], ""), value)
            if len(group) == 2 and key == "wallpaperplugin":
                found.setdefault(group[1], {})["plugin"] = value
            elif group[2:] == ["Wallpaper", PLUGIN, "General"] and key in KEYS:
                found.setdefault(group[1], {})[key] = value
            elif group[2:] == ["Wallpaper", IMAGE, "General"] and key == "Image":
                found.setdefault(group[1], {})["image"] = value
    return {number: values for number, values in found.items() if "plugin" in values}


def still():
    """La última imagen fija que se usó, para donde no puede haber un fondo animado."""
    return next((c["image"] for c in containments().values() if c["plugin"] == PLUGIN and c.get("image")), "")


def info():
    try:
        shown = screens()
    except (Failure, OSError, ValueError, LookupError, subprocess.TimeoutExpired):
        shown = []
    users, sizes = engine(), read_state().get("sizes") or {}

    def describe(numbers):
        """Lo elegido en esas pantallas; vacío donde no coinciden."""
        using = [number for number in numbers if shown[number].get("wallpaperPlugin") == PLUGIN]
        chosen = options([shown[number] for number in using])
        papers = {source(shown[number]) for number in using}
        chosen["Size"] = next(iter(found)) if len(found := {sizes.get(str(number), "original") for number in using}) == 1 else None
        return {"active": bool(using), "options": chosen, "filters": filters(chosen["FilterStr"], users), "wallpaper": papers.pop() if len(papers) == 1 else ""}

    names = outputs(len(shown)) if len(shown) > 1 else [("", None)] * len(shown)
    return {"installed": installed(), "system": plugin.status(), "profiles": sorted(users), **describe(range(len(shown))),
            "screens": [{"name": name, **describe([number])} for number, (name, _) in enumerate(names)],
            "shared": shared().get("enabled") is True, "muteAll": shared().get("MuteAllWallpapers") is True, "resizes": livecopies.available(),
            "wallpapers": wallpapers() if installed() else []}


# --- Cambiar el fondo -----------------------------------------------------------

def read_state():
    try:
        return json.loads(STATE.read_text())
    except (OSError, ValueError):
        return {}


def save(**changes):
    STATE.parent.mkdir(parents=True, exist_ok=True)
    # Atolon lo vigila: se escribe sin reemplazar el archivo.
    STATE.write_text(json.dumps({"busy": False, "error": "", "watching": None, **read_state(), **changes}, indent=4) + "\n")


def read_json(path):
    try:
        data = json.loads(path.read_text())
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    new = path.with_name(path.name + ".atolon-new")
    new.write_text(json.dumps(data, indent=4, ensure_ascii=False) + "\n")
    new.replace(path)


def shared():
    """Lo que el plugin usa en todas las pantallas, por encima de lo de cada una."""
    return read_json(SHARED)


def share(**changes):
    write_json(SHARED, {**shared(), **changes})
    # El plugin relee el archivo cuando recibe este aviso.
    run("gdbus", "emit", "--session", "--object-path", "/WallpaperSync", "--signal", f"{PLUGIN}.Sync.GlobalConfigChanged", "'atolon'")


def process():
    """El proceso del escritorio; vacío si no está."""
    try:
        return json.loads(run("busctl", "--user", "--json=short", "call", "org.freedesktop.DBus", "/", "org.freedesktop.DBus",
                              "GetConnectionUnixProcessID", "s", SHELL[0]))["data"][0]
    except (Failure, ValueError, LookupError, subprocess.TimeoutExpired):
        return None


def restore(before, common):
    """Con el escritorio cerrado: si no, volvería a cargar el fondo que lo cierra."""
    run("systemctl", "--user", "stop", SERVICE)
    if common:
        write_json(SHARED, common)
    for number, values in before.items():
        group = ["--file", str(DESKTOP), "--group", "Containments", "--group", number]
        run("kwriteconfig6", *group, "--key", "wallpaperplugin", values["plugin"])
        for key in KEYS:
            value = [values[key]] if key in values else ["--delete", ""]
            run("kwriteconfig6", *group, "--group", "Wallpaper", "--group", PLUGIN, "--group", "General", "--key", key, *value)
    # Después de varios cierres seguidos, systemd deja de intentarlo.
    subprocess.run(["systemctl", "--user", "reset-failed", SERVICE], capture_output=True, timeout=30)
    run("systemctl", "--user", "start", SERVICE)


def apply(path, only=None):
    item = project(Path(path))
    if not item:
        raise Failure("No se pudo leer el fondo")
    if not installed():
        raise Failure("Falta el plugin de fondos animados")
    shown = screens()
    if not shown:
        raise Failure("Plasma no responde")
    source = address(Path(item["value"]) / item["file"], item["type"])
    values = {"WallpaperSource": source, "WallpaperWorkShopId": Path(path).name, "FollowSteamUser": ""}
    # Si el anterior todavía está a prueba, se vuelve al último que anduvo.
    last = read_state().get("watching") or {}
    before = last["before"] if last.get("until", 0) > time.time() else containments()
    watching = {"id": uuid.uuid4().hex, "before": before, "process": process(), "shared": last.get("shared") if last.get("until", 0) > time.time() else shared(), "until": time.time() + WATCH}
    save(watching=watching)
    together = shared().get("enabled") is True
    # Las pantallas nuevas toman lo que ya se había elegido; las demás conservan lo suyo.
    known = {name: value for name, value in options(shown).items() if value is not None}
    known = {**DEFAULTS, **{key: value for key, value in (read_state().get("options") or {}).items() if key in OPTIONS}, **known}
    chosen = {key: value for key, value in known.items() if key not in values}
    sounding = any(screen.get("wallpaperPlugin") == PLUGIN and screen.get("MuteAudio") is False for screen in shown)
    texts = [part for key, value in values.items() for part in (key, "s", value)]
    for number, screen in enumerate(shown):
        if only not in (None, number) and not together:
            continue
        extra = {} if screen.get("wallpaperPlugin") == PLUGIN else {**chosen, "MuteAudio": sounding or chosen.get("MuteAudio", True)}
        shell("setWallpaper", "--", "sa{sv}u", PLUGIN, len(values) + len(extra), *texts, *parameters(extra, number), number)
    if together:
        share(**values)
    save(options=chosen)
    return watching


def touch(**changes):
    """Atolon relee todo cuando cambia el archivo."""
    save(changes=read_state().get("changes", 0) + 1, **changes)


def using(only=None):
    shown = screens()
    found = [(number, screen) for number, screen in enumerate(shown) if screen.get("wallpaperPlugin") == PLUGIN and only in (None, number)]
    if not found:
        raise Failure("No hay un fondo animado en uso")
    return shown, found


def change(key, value, only=None):
    """Una opción general, en una pantalla o en todas."""
    shown, found = using(only)
    if key == "Size":
        if value not in livecopies.SIZES:
            raise Failure("Valor no válido")
        if value != "original" and not livecopies.available():
            raise Failure("Falta ffmpeg")
        return touch(sizes={**(read_state().get("sizes") or {}), **{str(number): value for number, _ in found}})
    if key == "MuteAll":
        share(MuteAllWallpapers=valid(value, ("b",)))
        return touch()
    if key == "Shared":
        on = valid(value, ("b",))
        first = found[0][1]
        share(enabled=on, **({name: first[name] for name in SHARED_KEYS if name in first} if on else {}))
        return touch()
    if key not in OPTIONS:
        raise Failure("Valor no válido")
    value = valid(value, OPTIONS[key])
    if key == "MpvHwdec" and value not in ("auto", "no") or key == "FollowSteamUser" and value not in ("", *engine()) or key == "FilterStr" and not re.fullmatch("[01]*", value):
        raise Failure("Valor no válido")
    for number, screen in found:
        # Estas no se ven en el fondo que está andando hasta que relee sus opciones.
        again = ["PerOptChanged", "i", int(screen.get("PerOptChanged") or 0) + 1] if key in ("DisplayMode", "Volume", "Speed") else []
        shell("setWallpaper", "--", "sa{sv}u", PLUGIN, 2 if again else 1, *parameters({key: value}, number if only is None else 0), *again, number)
    if key in SHARED_KEYS and shared().get("enabled") is True:
        share(**{key: value})
    known = {name: old for name, old in (read_state().get("options") or {}).items() if name in OPTIONS}
    touch(options={**DEFAULTS, **known, **{name: old for name, old in options(shown).items() if old is not None}, key: value})


# --- Opciones de un fondo -------------------------------------------------------

def current(only=None):
    """El fondo en uso y el archivo donde el plugin guarda sus opciones."""
    papers = {source(screen) for _, screen in using(only)[1]}
    path = Path(papers.pop() if len(papers) == 1 else "")
    if not (path / "project.json").is_file():
        raise Failure("No se pudo leer el fondo")
    return path, OWN / f"{path.name}.json"


def paper(only=None):
    path, file = current(only)
    screen = using()[1][0][1]
    saved = read_json(file)
    item = project(path) or {}
    size = sum(f.stat().st_size for f in SHADERS.rglob("*") if f.is_file()) if SHADERS.is_dir() else 0
    return {"title": item.get("title", ""), "type": item.get("type", ""), "id": path.name, "favorite": path.name in favorites(screen).get("favor", []),
            "own": {key: saved.get(key) for key in OWN_OPTIONS},
            "properties": liveproperties.describe(path, saved.get("user_props") or {}), "shaders": str(SHADERS) if SHADERS.is_dir() else "", "shadersSize": size}


def reload_paper():
    """El plugin relee las opciones del fondo cuando cambia esta cuenta."""
    for number, screen in using()[1]:
        shell("setWallpaper", "--", "sa{sv}u", PLUGIN, 1, "PerOptChanged", "i", int(screen.get("PerOptChanged") or 0) + 1, number)
    touch()


def change_paper(what, key, value, only=None):
    path, file = current(only)
    saved = read_json(file)
    if what == "own":
        if key not in OWN_OPTIONS:
            raise Failure("Valor no válido")
        saved[key] = valid(value, OWN_OPTIONS[key])
    else:
        if not liveproperties.accepts(path, key, value):
            raise Failure("Valor no válido")
        saved["user_props"] = {**(saved.get("user_props") or {}), key: value}
    write_json(file, saved)
    reload_paper()


def favorite(on, only=None):
    path, _ = current(only)
    for number, screen in using()[1]:
        saved = favorites(screen)
        marked = [name for name in saved.get("favor", []) if name != path.name] + [path.name] * valid(on, ("b",))
        text = base64.b64encode(json.dumps({**saved, "favor": marked}).encode()).decode()
        shell("setWallpaper", "--", "sa{sv}u", PLUGIN, 1, "CustomConf", "s", text, number)
    touch()


def change_filter(index, on, only=None):
    chosen = options([screen for _, screen in using(only)[1]])
    marks = [item["on"] for item in filters(chosen["FilterStr"], engine())]
    marks[int(index)] = valid(on, ("b",))
    change("FilterStr", "".join("1" if mark else "0" for mark in marks), only)


def reset_paper(what, only=None):
    _, file = current(only)
    saved = read_json(file)
    gone = OWN_OPTIONS if what == "own" else ["user_props"]
    write_json(file, {key: value for key, value in saved.items() if key not in gone})
    reload_paper()


# --- Resolución -------------------------------------------------------------------

def plan(known):
    """Qué copia le toca a cada pantalla que muestra un video: su número, el fondo, su archivo y el tamaño."""
    shown, sizes, found = screens(), read_state().get("sizes") or {}, []
    places = outputs(len(shown))
    common = shared()
    together = common.get("enabled") is True
    for number, screen in enumerate(shown):
        values = {**screen, **common} if together else screen
        path = source(screen)
        item = project(Path(path)) if path and screen.get("wallpaperPlugin") == PLUGIN else None
        if not item or item["type"] != "video":
            continue
        file, size = Path(path) / item["file"], sizes.get(str(number), "original")
        if size != "original" and file not in known:
            try:
                known[file] = livecopies.probe(file)
            except (Failure, LookupError, ValueError, TypeError, StopIteration):
                known[file] = None
        # Extendido, cada pantalla muestra solo una parte del video.
        fits = size != "original" and known[file] and not (size == "screen" and values.get("SpanScreens"))
        found.append((number, path, file, livecopies.goal(size, known[file], places[number][1]) if fits else None, values.get("WallpaperSource") or ""))
    if together and found:
        # Una sola para todas: la que alcanza para la más grande.
        sizes = [size for *_, size, _ in found]
        found = [(number, path, file, None if None in sizes else max(sizes), now) for number, path, file, _, now in found]
    return found


def put(number, file, now):
    if local(now) == file:
        return
    if shared().get("enabled") is True:
        share(WallpaperSource=address(file, "video"))
    else:
        shell("setWallpaper", "--", "sa{sv}u", PLUGIN, 1, "WallpaperSource", "s", address(file, "video"), number)
    touch()


def fit():
    known, failed = {}, set()
    with locked(".copies"):
        while True:
            job = None
            with locked():
                for number, path, file, size, now in plan(known):
                    copy = livecopies.place(path, file, size) if size else file
                    if copy.is_file():
                        put(number, copy, now)
                    elif (file, size) in failed:
                        put(number, file, now)
                    else:
                        # Hasta que esté, sigue el que se ve.
                        job = job or (path, file, size)
            if not job:
                break
            try:
                livecopies.make(*job, lambda: any(job == (path, file, size) for _, path, file, size, _ in plan(known)))
            except (Failure, OSError) as problem:
                failed.add(job[1:])
                livecopies.save(error=str(problem))
    # Si el escritorio se cierra, se vuelve al anterior: su copia tiene que estar.
    while (read_state().get("watching") or {}).get("until", 0) > time.time():
        time.sleep(1)
    with locked(".copies"), locked():
        used = [screen.get("WallpaperSource") or "" for screen in screens()] + [values.get("WallpaperSource", "") for values in containments().values()]
        livecopies.clean({str(local(text)) for text in [*used, shared().get("WallpaperSource") or ""]})


def start_fit():
    if livecopies.COPIES.is_dir() or any(size != "original" for size in (read_state().get("sizes") or {}).values()):
        subprocess.Popen([sys.executable, "-B", __file__, "fit"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def watch(watching, locked):
    """Espera a que cargue; si el escritorio se cierra, devuelve el fondo anterior."""
    end = time.monotonic() + WATCH
    while time.monotonic() < end:
        time.sleep(0.5)
        current = read_state().get("watching") or {}
        if current.get("id") != watching["id"]:
            return
        if process() != watching["process"]:
            with locked():
                save(busy=True)
                restore(watching["before"], watching["shared"])
                save(busy=False, watching=None, error="Ese fondo cerró el escritorio y se volvió al anterior")
            return
    with locked():
        if (read_state().get("watching") or {}).get("id") == watching["id"]:
            save(watching=None)


def locked(kind=".lock"):
    STATE.parent.mkdir(parents=True, exist_ok=True)
    lock = open(STATE.with_suffix(kind), "w")
    fcntl.flock(lock, fcntl.LOCK_EX)
    return lock


def main(args):
    only = None
    if args[:1] == ["--screen"] and len(args) > 2 and args[1].isdecimal():
        only, args = int(args[1]), args[2:]
    if args == ["fit"]:
        fit()
        return 0
    if args == ["info"]:
        print(json.dumps(info()))
        return 0
    if args == ["paper"]:
        try:
            print(json.dumps(paper(only)))
        except (Failure, OSError, ValueError, LookupError, subprocess.TimeoutExpired):
            print("null")
        return 0
    if (len(args) == 3 and args[0] in ("set", "own", "property", "filter")) or args in (["favorite", "true"], ["favorite", "false"], ["reset", "own"], ["reset", "properties"]):
        try:
            with locked():
                if args[0] == "reset":
                    reset_paper(args[1], only)
                elif args[0] == "set":
                    change(args[1], json.loads(args[2]), only)
                elif args[0] == "filter":
                    change_filter(args[1], json.loads(args[2]), only)
                elif args[0] == "favorite":
                    favorite(json.loads(args[1]), only)
                else:
                    change_paper(args[0], args[1], json.loads(args[2]), only)
                save(error="")
            if args[0] == "set" and args[1] in ("Size", "Shared", "SpanScreens"):
                start_fit()
        except (Failure, OSError, ValueError, LookupError, subprocess.TimeoutExpired) as problem:
            save(error=str(problem) or type(problem).__name__)
            print(problem, file=sys.stderr)
            return 1
        return 0
    if len(args) != 2 or args[0] != "choose":
        print(__doc__, file=sys.stderr)
        return 2
    try:
        with locked():
            save(busy=True, error="")
            watching = apply(args[1], only)
            save(busy=False)
        start_fit()
        watch(watching, locked)
    except (Failure, OSError, ValueError, LookupError, subprocess.TimeoutExpired) as problem:
        save(busy=False, watching=None, error=str(problem) or type(problem).__name__)
        print(problem, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
