#!/usr/bin/env python3
"""Archivos y carpetas del usuario cuyo nombre contiene todas las palabras.

Uso: files.py PALABRA…

Recorre Documentos, Descargas, Escritorio, Imágenes, Videos y Música en el
momento, sin índice. Responde en JSON, primero los que mejor coinciden y, entre
iguales, los más nuevos.
"""
import json
import mimetypes
import os
import re
import sys
import time
import unicodedata
from pathlib import Path

LIMIT = 5
DEPTH = 6
SECONDS = 1.5
SKIP = {"node_modules", "__pycache__", "venv", "target"}
HOME = Path.home()


def plain(text):
    return "".join(c for c in unicodedata.normalize("NFD", text) if not unicodedata.combining(c)).lower()


def folders():
    config = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "user-dirs.dirs"
    try:
        found = re.findall(r'^XDG_(?:DESKTOP|DOWNLOAD|DOCUMENTS|MUSIC|PICTURES|VIDEOS)_DIR="(.+)"', config.read_text(), re.M)
    except OSError:
        found = []
    paths = [Path(p.replace("$HOME", str(HOME))) for p in found] or [HOME / n for n in ("Desktop", "Documents", "Downloads", "Music", "Pictures", "Videos")]
    # Una carpeta que no está definida apunta a la personal, que no se recorre.
    return [p for p in dict.fromkeys(paths) if p != HOME and p.is_dir()]


def search(words):
    hits, end = [], time.monotonic() + SECONDS
    pending = [(str(p), 1) for p in folders()]
    while pending and time.monotonic() < end:
        base, depth = pending.pop(0)
        try:
            entries = list(os.scandir(base))
        except OSError:
            continue
        for entry in entries:
            if entry.name.startswith("."):
                continue
            folder = entry.is_dir(follow_symlinks=False)
            if folder and entry.name not in SKIP and depth < DEPTH:
                pending.append((entry.path, depth + 1))
            name = plain(entry.name)
            if all(w in name for w in words):
                try:
                    hits.append((not name.startswith(words[0]), -entry.stat().st_mtime, entry.path, folder))
                except OSError:
                    pass
    return sorted(hits)[:LIMIT]


def icon(path, folder):
    if folder:
        return "folder"
    return (mimetypes.guess_type(path)[0] or "text/x-generic").replace("/", "-")


def main(args):
    words = plain(" ".join(args)).split()
    hits = search(words) if words else []
    print(json.dumps([{
        "path": path, "name": os.path.basename(path), "icon": icon(path, folder),
        "place": os.path.dirname(path).replace(str(HOME), "~", 1),
    } for _, _, path, folder in hits]))


if __name__ == "__main__":
    main(sys.argv[1:])
