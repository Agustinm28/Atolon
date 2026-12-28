#!/usr/bin/env python3
"""Desde cuándo está instalada cada app.

Uso: installed.py ID…   (ids de los accesos .desktop)

Las fechas de los archivos cambian con cada actualización. Por eso se usan las
de instalación de pacman y Flatpak; para lo demás, se recuerda cuándo apareció.
Responde con {id: segundos} en JSON.
"""
import json
import os
import re
import subprocess
import sys
from datetime import datetime
from pathlib import Path

HOME = Path.home()
STATE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "atolon/installed.json"
PACMAN = Path("/var/lib/pacman/local")
LOG = Path("/var/log/pacman.log")


def copies(ids):
    """Todos los accesos de cada id: puede haber una copia en la carpeta personal."""
    found = {}
    dirs = [os.environ.get("XDG_DATA_HOME") or str(HOME / ".local/share")]
    dirs += (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
    for base in (Path(d) / "applications" for d in dirs if d):
        for path in base.rglob("*.desktop"):
            name = str(path.relative_to(base))[:-len(".desktop")].replace("/", "-")
            if name in ids:
                found.setdefault(name, []).append(path)
    return found


def packages(paths):
    """Fecha en que se instaló el paquete de cada archivo; actualizarlo no la cambia."""
    wanted = {str(p)[1:]: p for p in paths}
    owner = {}
    for listing in PACMAN.glob("*/files") if wanted else ():
        for line in listing.read_text(errors="replace").splitlines():
            if line in wanted:
                # nombre-versión-revisión
                owner[wanted[line]] = listing.parent.name.rsplit("-", 2)[0]
    if not owner:
        return {}
    dates, names = {}, set(owner.values())
    first = None
    try:
        with LOG.open(errors="replace") as log:
            for line in log:
                if not first and (start := re.match(r"\[([^\]]+)\]", line)):
                    first = datetime.fromisoformat(start[1]).timestamp()
                if (hit := re.match(r"\[([^\]]+)\] \[ALPM\] installed (\S+) ", line)) and hit[2] in names:
                    dates[hit[2]] = datetime.fromisoformat(hit[1]).timestamp()
    except (OSError, ValueError):
        pass
    # Si no consta su instalación, es anterior al registro.
    return {path: date for path, name in owner.items() if (date := dates.get(name, first))}


def born(path):
    done = subprocess.run(["stat", "-c", "%W %Y", str(path)], capture_output=True, text=True)
    birth, changed = (done.stdout.split() + ["0", "0"])[:2]
    return float(birth if birth not in ("0", "-", "?") else changed)


def dates(ids):
    paths = copies(ids)
    package = packages([p for group in paths.values() for p in group])
    found = {}
    for name, group in paths.items():
        known = [package[p] for p in group if p in package]
        for path in group:
            if app := re.match(r"(.*/flatpak/app/[^/]+)/", os.path.realpath(path)):
                known.append(born(app[1]))
        found[name] = min(known or map(born, group))
    return found


def main(ids):
    try:
        saved = json.loads(STATE.read_text())
    except (OSError, ValueError):
        saved = {}
    # Las que ya no están se olvidan: si vuelven, cuentan como nuevas.
    current = {name: saved[name] for name in ids if name in saved}
    if new := set(ids) - set(current):
        current.update(dates(new))
    if current != saved:
        STATE.parent.mkdir(parents=True, exist_ok=True)
        STATE.write_text(json.dumps(current, indent=1) + "\n")
    print(json.dumps(current))


if __name__ == "__main__":
    main(sys.argv[1:])
