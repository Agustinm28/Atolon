#!/usr/bin/env python3
"""Instala Darkly y Klassy, los que dibujan las apps y los bordes de las ventanas.

Uso: styles.py install PARTE ESTILO

PARTE es la del aspecto que los necesita: shape, header u opacity. Instala lo que
falte, lo pone en uso y enciende esa parte; ESTILO es el que recibe look.py.

Salen de donde indica cada proyecto: en Arch, de su paquete de AUR, que se compila
como usuario; en Fedora, de su repositorio Copr. El avance queda en styles.json.
"""
import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
from colors import Failure  # noqa: E402
from plugin import Installer  # noqa: E402

# Nombre, cómo se reconoce entre los plugins de Qt, repositorio Copr y cuántas
# veces compila su receta: la de Klassy también arma la versión para Qt 5.
STYLES = {
    "klassy": ("Klassy", "org.kde.kdecoration3/org.kde.klassy.so", "errornointernet/klassy", 2),
    "darkly": ("Darkly", "styles/darkly*.so", "deltacopy/darkly", 1),
}
NEEDS = {"shape": ("klassy", "darkly"), "header": ("klassy",), "opacity": ("darkly",)}
PLUGINS = [Path(base) for base in ("/usr/lib/qt6/plugins", "/usr/lib64/qt6/plugins", "/usr/lib/x86_64-linux-gnu/qt6/plugins")]


def present(name):
    return any(any(base.glob(STYLES[name][1])) for base in PLUGINS)


def missing(part):
    return [name for name in NEEDS[part] if not present(name)]


def recipe_needs(text, name):
    """Lo que necesita una receta para compilar ese paquete; puede armar otros."""
    common, *packages = re.split(r"(?m)^(?=pkgname = )", text)
    own = next((p for p in packages if re.match(rf"pkgname = {re.escape(name)}\s*$", p, re.M)), "")
    return re.findall(r"(?m)^\s*(?:make)?depends = (\S+)", common + own)


class Styles(Installer):
    name = "styles"

    def __init__(self, names=()):
        super().__init__()
        self.names = names
        self.turns, self.turn, self.last = 1, 0, 0

    def compiling(self, line):
        # Cada compilación de la misma receta empieza a contar de cero.
        percent = re.match(r"\[\s*(\d+)%\]", line)
        if percent:
            if int(percent[1]) < self.last - 50:
                self.turn = min(self.turn + 1, self.turns - 1)
            self.last = int(percent[1])
            start, end = self.span
            self.advance(start + (end - start) * (self.turn + self.last / 100) / self.turns, "build")

    def arch(self):
        self.advance(2, "download")
        needed = ["base-devel", "git"]
        for name in self.names:
            self.run("git", "clone", "--depth", "1", f"https://aur.archlinux.org/{name}.git", self.work / name,
                     failure=f"No se pudo descargar: {STYLES[name][0]}")
            needed += recipe_needs((self.work / name / ".SRCINFO").read_text(), name)
        # pacman -T escribe las que faltan y termina con 127.
        lacking = self.ask("-T", *dict.fromkeys(needed))
        added = []
        if lacking:
            self.advance(5, "needs")
            before = set(self.ask("-Qq"))
            self.run("pkexec", "pacman", "-S", "--needed", "--noconfirm", "--asdeps", "--", *(re.split(r"[<>=]", name)[0] for name in lacking),
                     failure="No se pudieron instalar las dependencias. Actualizá el sistema y probá de nuevo")
            added = sorted(set(self.ask("-Qq")) - before)
        self.advance(12, "download")
        packages, each = [], (95 - 15) / len(self.names)
        for number, name in enumerate(self.names):
            self.span = (15 + each * number, 15 + each * (number + 1))
            self.turns, self.turn, self.last = STYLES[name][3], 0, 0
            packages.append(self.package(name, self.work / name, f"No se pudo compilar: {STYLES[name][0]}"))
        self.advance(95, "install")
        # Con la misma contraseña, quita lo que se agregó solo para compilar; -u deja lo que use otro paquete.
        script = 'count=$1; shift; pacman -U --noconfirm -- "${@:1:count}" || exit; shift "$count"; [ $# = 0 ] || pacman -Rnu --noconfirm -- "$@" || true'
        self.run("pkexec", "bash", "-c", script, "atolon", len(packages), *packages, *added, failure=f"No se pudo instalar: {self.titles()}")

    def fedora(self):
        self.advance(10, "install")
        script = 'for name; do dnf -y copr enable "$name" && dnf -y install "${name#*/}" || exit; done'
        self.run("pkexec", "sh", "-c", script, "atolon", *(STYLES[name][2] for name in self.names), failure=f"No se pudo instalar: {self.titles()}")

    def titles(self):
        return ", ".join(STYLES[name][0] for name in self.names)

    @staticmethod
    def ask(*args):
        return subprocess.run(["pacman", *args], capture_output=True, text=True, timeout=60).stdout.split()


def install(part, style):
    names = missing(part)
    if names:
        code = Styles(names).install(part=part)
        # Si se cerró el pedido de contraseña, no hay nada para encender.
        if code or missing(part):
            return code
    look = Path(__file__).with_name("look.py")
    return subprocess.run([sys.executable, "-B", str(look), "adopt", style, part]).returncode


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "install" and sys.argv[2] in NEEDS:
        sys.exit(install(*sys.argv[2:]))
    print(__doc__, file=sys.stderr)
    sys.exit(2)
