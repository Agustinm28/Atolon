#!/usr/bin/env python3
"""Comprueba lo que se puede sin abrir Atolon: versiones, traducciones, scripts y
el armado de los archivos. Lo usa GitHub Actions; también sirve antes de un cambio."""
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
problems = []


def pairs(path):
    def unique(items):
        keys = [key for key, _ in items]
        problems.extend(f"{path.name}: clave repetida: {key}" for key in {k for k in keys if keys.count(k) > 1})
        return dict(items)
    return unique


def load(path):
    try:
        return json.loads(path.read_text(), object_pairs_hook=pairs(path))
    except ValueError as problem:
        problems.append(f"{path.relative_to(ROOT)}: {problem}")
        return {}


def run(*command):
    done = subprocess.run([str(c) for c in command], cwd=ROOT, capture_output=True, text=True)
    if done.returncode:
        problems.append((done.stderr or done.stdout).strip() or f"falló: {command}")


used = set()
for file in ROOT.rglob("*.qml"):
    for text in re.findall(r'I18n\.tr\(("(?:[^"\\]|\\.)*")\)', file.read_text()):
        used.add(json.loads(text))
listed = set(re.findall(r'value: "(\w+)"', re.search(r"languages: \[.*?\]", (ROOT / "config/I18n.qml").read_text(), re.S)[0]))
for file in sorted((ROOT / "i18n").glob("*.json")):
    texts = load(file)
    problems.extend(f"{file.name}: sin traducir: {text}" for text in sorted(used - texts.keys()))
    if file.stem not in listed:
        problems.append(f"{file.name}: falta el idioma en config/I18n.qml")
for file in (ROOT / "themes").glob("*.json"):
    load(file)

for folder in ("platform", "services", "packaging"):
    for file in (ROOT / folder).rglob("*.py"):
        try:
            compile(file.read_text(), str(file), "exec")
        except SyntaxError as problem:
            problems.append(f"{file.relative_to(ROOT)}: {problem}")
run("sh", "-n", "install.sh")
run("sh", "-n", "bin/atolon")
run(sys.executable, "-B", "packaging/release.py", "--check")
run(sys.executable, "-B", "packaging/search.py", "--check")
with tempfile.TemporaryDirectory() as folder:
    run("sh", "install.sh", "--stage", folder)
    if not (Path(folder) / "shell.qml").is_file():
        problems.append("install.sh --stage no copió shell.qml")

print("\n".join(problems) or f"Todo en orden: {len(used)} textos")
sys.exit(bool(problems))
