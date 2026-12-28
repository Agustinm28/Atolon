#!/usr/bin/env python3
"""Reúne las versiones que pide el formulario de problemas de GitHub.

Escribe { text, url } en JSON. No envía nada: la dirección abre el formulario con
esos datos a la vista, y es la persona quien lo manda. Sin nombres de usuario, de
equipo ni de monitores.
"""
import json
import re
import shlex
import subprocess
import sys
from pathlib import Path
from urllib.parse import urlencode

sys.dont_write_bytecode = True
from update import ROOT, kind, version  # noqa: E402

FORM = "https://github.com/Agustinm28/Atolon/issues/new?"


def output(*command):
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=10).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def number(text):
    found = re.search(r"\d+(\.\d+)+", text)
    return found[0] if found else "?"


def qt():
    for folder in ("/usr/lib", "/usr/lib64", "/usr/lib/x86_64-linux-gnu", "/usr/lib/aarch64-linux-gnu"):
        library = Path(folder) / "libQt6Core.so.6"
        if library.exists():
            return library.resolve().name.partition(".so.")[2] or "?"
    return "?"


def distribution():
    try:
        found = re.search(r'^PRETTY_NAME="?([^"\n]+)', Path("/etc/os-release").read_text(), re.M)
    except OSError:
        found = None
    return found[1] if found else "?"


def graphics():
    cards = []
    for line in output("lspci", "-mm").splitlines():
        parts = shlex.split(line)
        if len(parts) > 3 and re.search("VGA|3D|Display", parts[1]):
            cards.append(f"{parts[2]} {parts[3]}")
    return " + ".join(cards) or "?"


def monitors():
    try:
        found = json.loads(output("kscreen-doctor", "-j"))["outputs"]
        sizes = []
        for monitor in found:
            if monitor.get("enabled"):
                mode = next(m for m in monitor["modes"] if m["id"] == monitor["currentModeId"])
                sizes.append(f'{mode["size"]["width"]}x{mode["size"]["height"]} @ {round(mode["refreshRate"])} Hz, {round(monitor["scale"] * 100)} %')
        return " + ".join(sizes) or "?"
    except (ValueError, KeyError, TypeError, StopIteration):
        return "?"


atolon = f"{version(ROOT) or '?'} ({kind()})"
system = "\n".join(f"- {name}: {value}" for name, value in {
    "Quickshell": number(output("qs", "--version")),
    "Plasma": number(output("plasmashell", "--version")),
    "Qt": qt(),
    "Distribution": distribution(),
    "Graphics card": graphics(),
    "Monitors (resolution, scale)": monitors(),
}.items())
url = FORM + urlencode({"template": "bug_report.yml", "version": atolon, "system": system})
print(json.dumps({"text": f"- Atolon: {atolon}\n{system}", "url": url}, ensure_ascii=False))
