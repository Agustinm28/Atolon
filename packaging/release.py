#!/usr/bin/env python3
"""Prepara una versión nueva: la agrega a releases.json con sus novedades.

Uso: release.py "novedad en español" "la misma en inglés" [otra "in English" …]

El número es año.día.mes.N; N vuelve a 1 cada día. No publica nada: al final
muestra los comandos para hacerlo.
"""
import json
import sys
import time
from pathlib import Path

LIST = Path(__file__).resolve().parents[1] / "releases.json"


def following(releases, today):
    used = [int(r["version"].rsplit(".", 1)[1]) for r in releases if r["version"].rsplit(".", 1)[0] == today]
    return f"{today}.{max(used, default=0) + 1}"


def main(notes):
    if not notes or len(notes) % 2 or not all(n.strip() for n in notes):
        print(__doc__, file=sys.stderr)
        return 2
    releases = json.loads(LIST.read_text())
    version = following(releases, time.strftime("%Y.%d.%m"))
    releases.insert(0, {"version": version, "es": notes[::2], "en": notes[1::2]})
    LIST.write_text(json.dumps(releases, indent=4, ensure_ascii=False) + "\n")
    print(f"""{version} está en releases.json. Para publicarla desde main:
  git commit -m "release: {version}" releases.json
  git tag {version}
  git push --atomic origin main {version}""")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
