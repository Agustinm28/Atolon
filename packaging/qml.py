#!/usr/bin/env python3
"""Busca errores de sintaxis en todos los archivos QML, con qmllint.

Solo la sintaxis: los tipos de Quickshell y de Plasma no están en GitHub Actions.
"""
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
lint = shutil.which("qmllint", path="/usr/lib/qt6/bin") or shutil.which("qmllint6") or shutil.which("qmllint")
if not lint:
    sys.exit("Falta qmllint (qt6-declarative)")
files = [str(f.relative_to(ROOT)) for f in sorted(ROOT.rglob("*.qml"))]
failed = 0
for file in files:
    done = subprocess.run([lint, "--bare", file], cwd=ROOT, capture_output=True, text=True)
    if done.returncode:
        failed += 1
        lines = (done.stdout + done.stderr).splitlines()
        print("\n".join(line for line in lines if line.endswith("[syntax]")) or f"{file}: qmllint terminó con {done.returncode}")
print(f"{failed} con errores" if failed else f"Todo en orden: {len(files)} archivos")
sys.exit(bool(failed or not files))
