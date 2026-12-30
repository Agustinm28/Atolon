"""Lo común de los tests: una carpeta personal vacía y programas de mentira.

Ningún test usa la configuración real, la red ni los programas de Plasma.
"""
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
for folder in ("services", "packaging", "platform/kde"):
    sys.path.insert(0, str(ROOT / folder))


class Sandbox(unittest.TestCase):
    def setUp(self):
        holder = tempfile.TemporaryDirectory(prefix="atolon-test-")
        self.addCleanup(holder.cleanup)
        self.home = Path(holder.name).resolve()
        self.bin = self.home / "bin"
        self.bin.mkdir()
        self.env = {
            "HOME": str(self.home), "PATH": f"{self.bin}:/usr/bin:/bin", "LANG": "C.UTF-8", "PYTHONDONTWRITEBYTECODE": "1",
            **{f"XDG_{name}_HOME": str(self.home / name.lower()) for name in ("CONFIG", "DATA", "STATE", "CACHE")},
            "XDG_RUNTIME_DIR": str(self.home / "run"),
        }
        # Sin una pantalla, el verdadero se cierra con un fallo que queda en el registro
        # del sistema. El test que lo necesita pone el suyo.
        screens = self.bin / "kscreen-doctor"
        screens.write_text("#!/bin/sh\nexit 1\n")
        screens.chmod(0o755)

    def fake(self, name, script="exit 0"):
        """Un programa que anota cómo lo llamaron en vez de hacer algo."""
        file = self.bin / name
        file.write_text(f'#!/bin/sh\nprintf "%s\\n" "{name} $*" >> "{self.home}/calls"\n{script}\n')
        file.chmod(0o755)

    def calls(self):
        file = self.home / "calls"
        return file.read_text().splitlines() if file.exists() else []

    def python(self, *args):
        return subprocess.run([sys.executable, "-B", *map(str, args)], env=self.env, cwd=self.home, capture_output=True, text=True, timeout=30)
