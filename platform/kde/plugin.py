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
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache") / "atolon"
RELEASE = Path(os.environ.get("ATOLON_OS_RELEASE") or "/etc/os-release")
# Del avance total, dónde empieza y termina la compilación.
BUILD = (35, 95)


class Cancelled(Exception):
    pass


def system(build=True):
    """arch, fedora o vacío si no se puede instalar solo; build: si además hay que compilar."""
    try:
        text = RELEASE.read_text()
    except OSError:
        return ""
    names = " ".join(re.findall(r'^ID(?:_LIKE)?="?([^"\n]*)', text, re.M)).split()
    if platform.machine() != "x86_64" or not shutil.which("pkexec"):
        return ""
    if "arch" in names and shutil.which("pacman") and (not build or shutil.which("makepkg")):
        return "arch"
    # Las ediciones atómicas instalan de otra manera y piden reiniciar.
    if "fedora" in names and shutil.which("dnf") and not Path("/run/ostree-booted").exists():
        return "fedora"
    return ""


class Installer:
    """Lo común de las instalaciones. El nombre es el de sus archivos: avance, registro y carpeta de trabajo."""
    name = "plugin"

    def __init__(self):
        self.state = CONFIG / f"atolon/{self.name}.json"
        self.work = CACHE / self.name
        self.log = None
        self.progress = 0
        self.span = BUILD

    def save(self, **changes):
        current = {"running": False, "step": "", "progress": 0, "error": ""}
        try:
            current.update(json.loads(self.state.read_text()))
        except (OSError, ValueError):
            pass
        text = json.dumps({**current, **changes}, indent=4) + "\n"
        self.state.parent.mkdir(parents=True, exist_ok=True)
        # Atolon lo vigila: se escribe sin reemplazar el archivo.
        if not self.state.exists() or self.state.read_text() != text:
            self.state.write_text(text)

    def reserve(self):
        self.state.parent.mkdir(parents=True, exist_ok=True)
        lock = open(self.state.with_suffix(".lock"), "w")
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            lock.close()
            return None
        return lock

    def status(self):
        """Si el instalador murió a la mitad, no puede seguir figurando como en curso."""
        held = self.reserve()
        if held:
            with held:
                try:
                    if json.loads(self.state.read_text()).get("running"):
                        self.save(running=False, error="La instalación se interrumpió")
                except (OSError, ValueError):
                    pass
        return system()

    def install(self, **extra):
        held = self.reserve()
        if not held:
            return 0
        with held:
            kind = system()
            self.save(running=True, step="download", progress=0, error="", **extra)
            try:
                if not kind:
                    raise Failure("En este sistema hay que instalarlo a mano")
                CACHE.mkdir(parents=True, exist_ok=True)
                shutil.rmtree(self.work, ignore_errors=True)
                with open(CACHE / f"{self.name}.log", "w") as self.log:
                    getattr(self, kind)()
                    self.advance(100)
            except Cancelled:
                self.save(running=False, step="", progress=0)
            except (Failure, OSError, ValueError, subprocess.TimeoutExpired) as problem:
                self.save(running=False, error=str(problem) or type(problem).__name__)
                print(problem, file=sys.stderr)
                return 1
            else:
                self.save(running=False, step="")
            finally:
                shutil.rmtree(self.work, ignore_errors=True)
        return 0

    def advance(self, progress, step=None):
        progress = max(self.progress, min(100, int(progress)))
        if step or progress > self.progress:
            self.progress = progress
            self.save(progress=progress, **({"step": step} if step else {}))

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
        start, end = self.span
        if found and int(found[2]):
            # Las cuentas cortas son de la configuración, no de la compilación.
            if int(found[2]) >= 20:
                self.advance(start + (end - start) * int(found[1]) / int(found[2]), "build")
        elif percent:
            self.advance(start + (end - start) * int(percent[1]) / 100, "build")
        elif re.match(r"Submodule path .*checked out", line) and self.progress < start - 4:
            self.advance(self.progress + 3)

    def package(self, name, folder, failure):
        """Arma con makepkg el paquete de una receta de AUR ya descargada."""
        env = {"PKGDEST": str(folder), "SRCDEST": str(folder), "BUILDDIR": str(folder / "build")}
        self.run("nice", "makepkg", "--noconfirm", "--nocheck", cwd=folder, env=env, read=self.compiling, failure=failure)
        # La receta puede armar otros, como el de los datos de depuración: nombre-versión-entrega-arquitectura.
        found = [file for file in folder.glob(f"{name}-*.pkg.tar*") if file.suffix != ".sig" and file.name.rsplit("-", 3)[0] == name]
        if len(found) != 1:
            raise Failure(failure)
        return found[0]

    def arch(self):
        self.advance(2, "download")
        self.run("git", "clone", "--depth", "1", AUR_REPO, self.work, failure="No se pudo descargar el plugin")
        recipe = (self.work / ".SRCINFO").read_text()
        needed = ["base-devel", "git", *re.findall(r"^\s*(?:make)?depends = (\S+)", recipe, re.M)]
        # pacman -T escribe las que faltan y termina con 127.
        missing = subprocess.run(["pacman", "-T", *needed], capture_output=True, text=True, timeout=60).stdout.split()
        if missing:
            self.advance(5, "needs")
            names = [re.split(r"[<>=]", name)[0] for name in missing]
            self.run("pkexec", "pacman", "-S", "--needed", "--noconfirm", "--asdeps", "--", *names,
                     failure="No se pudieron instalar las dependencias. Actualizá el sistema y probá de nuevo")
        self.advance(12, "download")
        package = self.package(AUR, self.work, "No se pudo compilar el plugin")
        self.advance(BUILD[1], "install")
        self.run("pkexec", "pacman", "-U", "--noconfirm", "--", package, failure="No se pudo instalar el plugin")

    def fedora(self):
        tools = [name for name in ("git", "rpm-build", "gcc-c++") if subprocess.run(["rpm", "-q", name], capture_output=True, timeout=60).returncode]
        self.advance(2, "download")
        if "git" in tools:
            self.run("pkexec", "dnf", "install", "-y", *tools, failure="No se pudieron instalar las dependencias. Actualizá el sistema y probá de nuevo")
            tools = []
        self.run("git", "clone", "--depth", "1", "--recurse-submodules", "--shallow-submodules", REPO, self.work, read=self.compiling, failure="No se pudo descargar el plugin")
        spec = self.work / "rpm/wek.spec"
        needed = [name for line in re.findall(r"^BuildRequires:\s*(.+)$", spec.read_text(), re.M) for name in re.sub(r"\s*[<>=]+\s*\S+", "", line).split()]
        missing = tools + [name for name in needed if subprocess.run(["rpm", "-q", "--whatprovides", name], capture_output=True, timeout=60).returncode]
        if missing:
            self.advance(25, "needs")
            self.run("pkexec", "dnf", "install", "-y", *missing, failure="No se pudieron instalar las dependencias. Actualizá el sistema y probá de nuevo")
        self.advance(BUILD[0], "build")
        commit = self.run("git", "-C", self.work, "rev-parse", "HEAD", failure="No se pudo descargar el plugin")[-1]
        top = self.work / "rpmbuild"
        self.run("nice", "rpmbuild", "-bb", "--define", f"_topdir {top}", "--define", f"commit {commit}", "--define", f"reporoot {self.work}",
                 "--define", "glslang_ver 11.8.0", "--undefine=_disable_source_fetch", spec, read=self.compiling, failure="No se pudo compilar el plugin")
        packages = [file for file in top.glob("RPMS/*/*.rpm") if "-debug" not in file.name]
        if not packages:
            raise Failure("No se pudo compilar el plugin")
        self.advance(BUILD[1], "install")
        self.run("pkexec", "dnf", "install", "-y", *packages, failure="No se pudo instalar el plugin")


def status():
    return Installer().status()


if __name__ == "__main__":
    if sys.argv[1:] == ["install"]:
        sys.exit(Installer().install())
    if sys.argv[1:] == ["status"]:
        print(status())
        sys.exit(0)
    print(__doc__, file=sys.stderr)
    sys.exit(2)
