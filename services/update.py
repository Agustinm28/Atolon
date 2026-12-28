#!/usr/bin/env python3
"""Busca versiones nuevas de Atolon y las instala.

Uso: update.py status | check | install | rollback
              | watch TÍTULO TEXTO BOTÓN

status revisa cómo está instalado, sin usar la red. watch es la búsqueda
automática: avisa una sola vez por versión y no muestra los errores de conexión.
Solo se instala lo que copió install.sh; un paquete lo actualiza su gestor, y un
repositorio, git. El resultado queda en update.json, que lee la configuración.
"""
import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time
import urllib.error
import urllib.request
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
HOME = Path.home()
TARGET = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share") / "atolon"
PREVIOUS = TARGET.with_name("atolon.previous")
STATE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "atolon/update.json"
UNIT = "atolon.service"
# Las variables son para las pruebas.
LIST = os.environ.get("ATOLON_RELEASES") or "https://github.com/Agustinm28/Atolon/releases/latest/download/releases.json"
ARCHIVE = os.environ.get("ATOLON_ARCHIVE") or "https://codeload.github.com/Agustinm28/Atolon/tar.gz/refs/tags/{}"
DAY = 24 * 3600


class Failure(Exception):
    pass


def order(version):
    """2026.12.29.1 es año.mes.día.número. Las tres primeras, del 28 de diciembre de
    2026, tenían el día antes que el mes: 2026.28.12.1."""
    found = re.fullmatch(r"(\d{4})\.(\d{2})\.(\d{2})\.(\d{1,4})", str(version))
    if not found:
        raise Failure("La lista de versiones no es válida")
    year, month, day, number = map(int, found.groups())
    if month > 12:
        month, day = day, month
    return year, month, day, number


def releases(text):
    try:
        found = [{"version": r["version"], **{lang: [str(n) for n in r.get(lang, [])] for lang in ("es", "en")}} for r in json.loads(text)]
    except (ValueError, TypeError, KeyError, AttributeError):
        raise Failure("La lista de versiones no es válida")
    return sorted(found, key=lambda r: order(r["version"]), reverse=True)


def version(folder):
    """La que tiene esa carpeta, o "" si no se sabe."""
    try:
        return releases((folder / "releases.json").read_text())[0]["version"]
    except (OSError, IndexError, Failure):
        return ""


# --- Estado -----------------------------------------------------------------

def kind():
    if ROOT == TARGET.resolve():
        return "installed"
    return "package" if ROOT.is_relative_to("/usr") else "repository"


def read_state():
    try:
        return json.loads(STATE.read_text())
    except (OSError, ValueError):
        return {}


def save(**changes):
    current = {"known": [], "checked": 0, "next": 0, "notified": "", "step": "", "error": "", **read_state(), **changes}
    installed = version(ROOT)
    older = version(PREVIOUS) if kind() == "installed" else ""
    current.update(kind=kind(), current=installed, previous=older if older and installed and order(older) < order(installed) else "")
    # Lo encontrado en la última búsqueda que es más nuevo que lo instalado.
    current["news"] = [r for r in current["known"] if installed and order(r["version"]) > order(installed)]
    text = json.dumps(current, indent=4, ensure_ascii=False) + "\n"
    if not STATE.exists() or STATE.read_text() != text:
        STATE.parent.mkdir(parents=True, exist_ok=True)
        # Atolon lo vigila: se escribe sin reemplazar el archivo.
        STATE.write_text(text)
    return current


def reserve():
    """Una tarea por vez. Se suelta sola al terminar, aunque el proceso muera."""
    STATE.parent.mkdir(parents=True, exist_ok=True)
    held = open(STATE.parent / ".update.lock", "w")
    try:
        fcntl.flock(held, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        held.close()
        return None
    return held


# --- Red --------------------------------------------------------------------

def download(url, limit):
    request = urllib.request.Request(url, headers={"User-Agent": "Atolon"})
    try:
        with urllib.request.urlopen(request, timeout=20) as answer:
            body = answer.read(limit + 1)
    except urllib.error.HTTPError as problem:
        if problem.code == 404:
            raise Failure("Todavía no hay versiones publicadas")
        raise Failure(f"GitHub no respondió bien: {problem.code}")
    except OSError:
        raise Failure("No se pudo conectar con GitHub")
    if len(body) > limit:
        raise Failure("La descarga es más grande de lo esperado")
    return body


def check():
    found = releases(download(LIST, 2_000_000).decode(errors="replace"))
    now = int(time.time())
    return save(known=found[:10], checked=now, next=now + DAY)


def watch(title, text, button):
    try:
        news = check()["news"]
    except Failure:
        save(next=int(time.time()) + DAY // 8)
        return
    if not news or news[0]["version"] == read_state().get("notified"):
        return
    save(notified=news[0]["version"])
    # Espera el clic en el botón, pero no para siempre.
    script = '[ "$(timeout 3600 notify-send --app-name=Atolon --icon="$1/assets/atolon.svg" --action=open="$4" "$2" "$3")" = open ] && exec "$1/bin/atolon" settings updates'
    subprocess.Popen(["/bin/sh", "-c", script, "sh", str(ROOT), title, f"{text} {news[0]['version']}", button], start_new_session=True,
                     cwd=HOME, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


# --- Instalación ------------------------------------------------------------

def run(*args):
    return subprocess.run([str(a) for a in args], capture_output=True, text=True, timeout=120, cwd=HOME)


def systemctl(*args):
    return run("systemctl", "--user", *args).stdout.strip()


def answers():
    return run("qs", "ipc", "-p", TARGET, "show").returncode == 0


def running():
    """Quién tiene abierta la barra: el servicio, la terminal o nadie."""
    if systemctl("is-active", UNIT) == "active":
        return "service"
    return "manual" if answers() else ""


def restart(how):
    if how == "service":
        # Tras varios inicios fallidos, systemd deja de intentarlo.
        systemctl("reset-failed", UNIT)
        systemctl("restart", UNIT)
    elif how == "manual":
        run("qs", "kill", "-p", TARGET)
        time.sleep(0.5)
        subprocess.Popen([str(TARGET / "bin/atolon")], start_new_session=True, cwd=HOME,
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def healthy(how):
    """La barra carga y sigue en pie unos segundos después."""
    if not how:
        return True
    for _ in range(40):
        if answers():
            break
        time.sleep(0.5)
    else:
        return False
    pid = systemctl("show", UNIT, "--property=MainPID", "--value")
    time.sleep(3)
    return answers() and (how != "service" or systemctl("show", UNIT, "--property=MainPID", "--value") == pid)


def register():
    run(sys.executable, "-B", TARGET / "platform/kde/session.py", "register")


def swap():
    """Cambia la versión instalada por la anterior, y al revés."""
    aside = TARGET.with_name("atolon.swap")
    shutil.rmtree(aside, ignore_errors=True)
    TARGET.rename(aside)
    try:
        PREVIOUS.rename(TARGET)
    except OSError:
        aside.rename(TARGET)
        raise
    aside.rename(PREVIOUS)


def unpack(body, folder):
    archive = folder / "atolon.tar.gz"
    archive.write_bytes(body)
    try:
        with tarfile.open(archive) as tar:
            tar.extractall(folder / "files", filter="data")
    except (tarfile.TarError, OSError, EOFError):
        raise Failure("La descarga llegó dañada")
    inside = list((folder / "files").iterdir())
    if len(inside) != 1 or not (inside[0] / "install.sh").is_file():
        raise Failure("La descarga llegó dañada")
    return inside[0]


def install():
    if kind() != "installed":
        raise Failure("Esta copia de Atolon no se actualiza sola")
    save(step="download", error="")
    news = check()["news"]
    if not news:
        save(step="")
        return
    wanted = news[0]["version"]
    with tempfile.TemporaryDirectory(prefix="atolon-update-") as folder:
        source = unpack(download(ARCHIVE.format(wanted), 100_000_000), Path(folder))
        if version(source) != wanted:
            raise Failure("La descarga no es la versión esperada")
        ready = run("sh", source / "install.sh", "--check")
        if ready.returncode:
            lines = [line.strip() for line in ready.stderr.splitlines() if line.strip()]
            raise Failure("Faltan dependencias: " + (lines[-1] if lines else "install.sh --check"))
        save(step="install")
        how = running()
        # Cambia los archivos de una vez, deja la anterior al lado y reinicia el servicio.
        done = run("sh", source / "install.sh")
    if version(TARGET) != wanted:
        raise Failure("No se pudo instalar: " + (done.stderr or done.stdout).strip()[-300:])
    save(step="restart")
    if how == "manual":
        restart(how)
    if not healthy(how):
        swap()
        register()
        restart(how)
        # La que no anda no sirve para volver atrás.
        shutil.rmtree(PREVIOUS, ignore_errors=True)
        save(notified=wanted)
        raise Failure(f"La versión nueva no arrancó y volvió la anterior: {wanted}")
    save(step="")


def rollback():
    if kind() != "installed" or not save()["previous"]:
        raise Failure("No hay una versión anterior guardada")
    how = running()
    # No vuelve a avisar por la que se quita, pero sigue disponible en la página.
    save(step="restart", error="", notified=version(TARGET))
    swap()
    register()
    restart(how)
    if not healthy(how):
        swap()
        register()
        restart(how)
        raise Failure("La versión anterior no arrancó y sigue la actual")
    shutil.rmtree(PREVIOUS, ignore_errors=True)
    save(step="")


def main(args):
    actions = {"status": lambda: save(step=""), "check": check, "install": install, "rollback": rollback, "watch": watch}
    if not args or args[0] not in actions or len(args) != (4 if args[0] == "watch" else 1):
        print(__doc__, file=sys.stderr)
        return 2
    held = reserve()
    if held is None:
        return 0
    try:
        if args[0] == "check":
            save(step="check", error="")
        actions[args[0]](*args[1:])
        if args[0] == "check":
            save(step="")
    except Exception as problem:
        save(step="", error=str(problem) or type(problem).__name__)
        print(problem, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
