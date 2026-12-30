#!/usr/bin/env python3
"""Instala wallpaper-engine-kde-plugin, el plugin de Plasma para los fondos animados.

Uso: plugin.py install | status

En Arch compila el paquete de AUR que mantiene el autor del plugin; en Fedora, el
RPM que trae el proyecto. Siempre queda como un paquete del sistema, que se puede
quitar como cualquier otro. Se compila como usuario: solo las dependencias y el
paquete ya armado piden la contraseña de administrador.

El avance queda en plugin.json, y lo que dijeron los programas, en plugin.log.
"""
import fcntl
import json
import os
import platform
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
from colors import CONFIG, HOME, Failure  # noqa: E402

AUR = "wallpaper-engine-kde-plugin-git"
AUR_REPO = f"https://aur.archlinux.org/{AUR}.git"
REPO = "https://github.com/RainyPixel/wallpaper-engine-kde-plugin.git"
STATE = CONFIG / "atolon/plugin.json"
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache") / "atolon"
WORK = CACHE / "plugin"
LOG = CACHE / "plugin.log"
RELEASE = Path(os.environ.get("ATOLON_OS_RELEASE") or "/etc/os-release")
# Del avance total, dónde empieza y termina la compilación.
BUILD = (35, 95)


class Cancelled(Exception):
    pass


def system():
    """arch, fedora o vacío si no se puede instalar solo."""
    try:
        text = RELEASE.read_text()
    except OSError:
        return ""
    names = " ".join(re.findall(r'^ID(?:_LIKE)?="?([^"\n]*)', text, re.M)).split()
    if platform.machine() != "x86_64" or not shutil.which("pkexec"):
        return ""
    if "arch" in names and shutil.which("pacman") and shutil.which("makepkg"):
        return "arch"
    # Las ediciones atómicas instalan de otra manera y piden reiniciar.
    if "fedora" in names and shutil.which("dnf") and not Path("/run/ostree-booted").exists():
        return "fedora"
    return ""


def save(**changes):
    current = {"running": False, "step": "", "progress": 0, "error": ""}
    try:
        current.update(json.loads(STATE.read_text()))
    except (OSError, ValueError):
        pass
    text = json.dumps({**current, **changes}, indent=4) + "\n"
    STATE.parent.mkdir(parents=True, exist_ok=True)
    # Atolon lo vigila: se escribe sin reemplazar el archivo.
    if not STATE.exists() or STATE.read_text() != text:
        STATE.write_text(text)


def reserve():
    STATE.parent.mkdir(parents=True, exist_ok=True)
    lock = open(STATE.with_suffix(".lock"), "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        lock.close()
        return None
    return lock


def status():
    """Si el instalador murió a la mitad, no puede seguir figurando como en curso."""
    held = reserve()
    if held:
        with held:
            try:
                if json.loads(STATE.read_text()).get("running"):
                    save(running=False, error="La instalación se interrumpió")
            except (OSError, ValueError):
                pass
    return system()


class Installer:
    def __init__(self, log):
        self.log = log
        self.progress = 0

    def advance(self, progress, step=None):
        progress = max(self.progress, min(100, int(progress)))
        if step or progress > self.progress:
            self.progress = progress
            save(progress=progress, **({"step": step} if step else {}))

    def run(self, *args, failure, read=None, **options):
        """Corre un programa y deja lo que dice en el registro; read recibe cada línea."""
        self.log.write(f"\n$ {' '.join(map(str, args))}\n")
        options["env"] = {**os.environ, "LC_ALL": "C.UTF-8", "GIT_TERMINAL_PROMPT": "0", **options.get("env", {})}
        lines = []
        with subprocess.Popen(list(map(str, args)), stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                              text=True, errors="replace", **options) as process:
            for line in process.stdout:
                self.log.write(line)
                lines.append(line.rstrip("\n"))
                if read:
                    read(line)
        self.log.flush()
        # 126: se cerró el pedido de contraseña.
        if process.returncode == 126 and args[0] == "pkexec":
            raise Cancelled
        if process.returncode:
            raise Failure(failure)
        return lines

    def compiling(self, line):
        """Ninja cuenta los archivos y make da el porcentaje."""
        found = re.match(r"\[(\d+)/(\d+)\]", line)
        percent = re.match(r"\[\s*(\d+)%\]", line)
        start, end = BUILD
        if found and int(found[2]):
            # Las cuentas cortas son de la configuración, no de la compilación.
            if int(found[2]) >= 20:
                self.advance(start + (end - start) * int(found[1]) / int(found[2]), "build")
        elif percent:
            self.advance(start + (end - start) * int(percent[1]) / 100, "build")
        elif re.match(r"Submodule path .*checked out", line) and self.progress < start - 4:
            self.advance(self.progress + 3)

    def arch(self):
        self.advance(2, "download")
        self.run("git", "clone", "--depth", "1", AUR_REPO, WORK, failure="No se pudo descargar el plugin")
        recipe = (WORK / ".SRCINFO").read_text()
        needed = ["base-devel", "git", *re.findall(r"^\s*(?:make)?depends = (\S+)", recipe, re.M)]
        # pacman -T escribe las que faltan y termina con 127.
        missing = subprocess.run(["pacman", "-T", *needed], capture_output=True, text=True, timeout=60).stdout.split()
        if missing:
            self.advance(5, "needs")
            names = [re.split(r"[<>=]", name)[0] for name in missing]
            self.run("pkexec", "pacman", "-S", "--needed", "--noconfirm", "--asdeps", "--", *names,
                     failure="No se pudieron instalar las dependencias. Actualizá el sistema y probá de nuevo")
        self.advance(12, "download")
        env = {"PKGDEST": str(WORK), "SRCDEST": str(WORK), "BUILDDIR": str(WORK / "build")}
        self.run("nice", "makepkg", "--noconfirm", "--nocheck", cwd=WORK, env=env, read=self.compiling, failure="No se pudo compilar el plugin")
        # Según la configuración, también arma uno con los datos de depuración.
        packages = [file for file in WORK.glob(f"{AUR}-*.pkg.tar*") if file.suffix != ".sig" and not file.name.startswith(f"{AUR}-debug-")]
        if len(packages) != 1:
            raise Failure("No se pudo compilar el plugin")
        self.advance(BUILD[1], "install")
        self.run("pkexec", "pacman", "-U", "--noconfirm", "--", packages[0], failure="No se pudo instalar el plugin")

    def fedora(self):
        tools = [name for name in ("git", "rpm-build", "gcc-c++") if subprocess.run(["rpm", "-q", name], capture_output=True, timeout=60).returncode]
        self.advance(2, "download")
        if "git" in tools:
            self.run("pkexec", "dnf", "install", "-y", *tools, failure="No se pudieron instalar las dependencias. Actualizá el sistema y probá de nuevo")
            tools = []
        self.run("git", "clone", "--depth", "1", "--recurse-submodules", "--shallow-submodules", REPO, WORK, read=self.compiling, failure="No se pudo descargar el plugin")
        spec = WORK / "rpm/wek.spec"
        needed = [name for line in re.findall(r"^BuildRequires:\s*(.+)$", spec.read_text(), re.M) for name in re.sub(r"\s*[<>=]+\s*\S+", "", line).split()]
        missing = tools + [name for name in needed if subprocess.run(["rpm", "-q", "--whatprovides", name], capture_output=True, timeout=60).returncode]
        if missing:
            self.advance(25, "needs")
            self.run("pkexec", "dnf", "install", "-y", *missing, failure="No se pudieron instalar las dependencias. Actualizá el sistema y probá de nuevo")
        self.advance(BUILD[0], "build")
        commit = self.run("git", "-C", WORK, "rev-parse", "HEAD", failure="No se pudo descargar el plugin")[-1]
        top = WORK / "rpmbuild"
        self.run("nice", "rpmbuild", "-bb", "--define", f"_topdir {top}", "--define", f"commit {commit}", "--define", f"reporoot {WORK}",
                 "--define", "glslang_ver 11.8.0", "--undefine=_disable_source_fetch", spec, read=self.compiling, failure="No se pudo compilar el plugin")
        packages = [file for file in top.glob("RPMS/*/*.rpm") if "-debug" not in file.name]
        if not packages:
            raise Failure("No se pudo compilar el plugin")
        self.advance(BUILD[1], "install")
        self.run("pkexec", "dnf", "install", "-y", *packages, failure="No se pudo instalar el plugin")


def install():
    held = reserve()
    if not held:
        return 0
    with held:
        kind = system()
        save(running=True, step="download", progress=0, error="")
        try:
            if not kind:
                raise Failure("En este sistema hay que instalarlo a mano")
            CACHE.mkdir(parents=True, exist_ok=True)
            shutil.rmtree(WORK, ignore_errors=True)
            with open(LOG, "w") as log:
                installer = Installer(log)
                getattr(installer, kind)()
                installer.advance(100)
        except Cancelled:
            save(running=False, step="", progress=0)
        except (Failure, OSError, ValueError, subprocess.TimeoutExpired) as problem:
            save(running=False, error=str(problem) or type(problem).__name__)
            print(problem, file=sys.stderr)
            return 1
        else:
            save(running=False, step="")
        finally:
            shutil.rmtree(WORK, ignore_errors=True)
    return 0


if __name__ == "__main__":
    if sys.argv[1:] == ["install"]:
        sys.exit(install())
    if sys.argv[1:] == ["status"]:
        print(status())
        sys.exit(0)
    print(__doc__, file=sys.stderr)
    sys.exit(2)
