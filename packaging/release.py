#!/usr/bin/env python3
"""Prepara una versión nueva: la agrega a releases.json con sus novedades.

Uso: release.py "novedad en español" "la misma en inglés" [otra "in English" …]
     release.py --check | --notes

El número es año.día.mes.N; N vuelve a 1 cada día. No publica nada: eso lo hace
GitHub Actions cuando el cambio llega a main. --check comprueba la lista y muestra
la versión más nueva, y --notes, sus novedades en Markdown: los usa Actions.
"""
import json
import re
import sys
import time
from pathlib import Path

LIST = Path(__file__).resolve().parents[1] / "releases.json"


def following(releases, today):
    used = [int(r["version"].rsplit(".", 1)[1]) for r in releases if r["version"].rsplit(".", 1)[0] == today]
    return f"{today}.{max(used, default=0) + 1}"


def check(releases):
    """La primera tiene que ser la más nueva, sin repetir, con fechas y novedades."""
    dates = []
    for release in releases:
        found = re.fullmatch(r"(\d{4}\.\d{2}\.\d{2})\.([1-9]\d{0,3})", release["version"])
        if not found:
            raise ValueError(f"número no válido: {release['version']}")
        dates.append((time.strptime(found[1], "%Y.%d.%m")[:3], int(found[2])))
        if not release["es"] or len(release["es"]) != len(release["en"]):
            raise ValueError(f"faltan novedades en algún idioma: {release['version']}")
    if not dates or dates != sorted(set(dates), reverse=True):
        raise ValueError("las versiones no están ordenadas de la más nueva a la más vieja")
    return releases[0]


def markdown(release):
    lists = ["\n".join(f"- {note}" for note in release[lang]) for lang in ("en", "es")]
    return f"{lists[0]}\n\n**Español**\n\n{lists[1]}"


def main(notes):
    if notes in (["--check"], ["--notes"]):
        try:
            newest = check(json.loads(LIST.read_text()))
        except (ValueError, KeyError, TypeError) as problem:
            print(f"releases.json: {problem}", file=sys.stderr)
            return 1
        print(newest["version"] if notes == ["--check"] else markdown(newest))
        return 0
    if not notes or len(notes) % 2 or not all(n.strip() for n in notes):
        print(__doc__, file=sys.stderr)
        return 2
    releases = json.loads(LIST.read_text())
    version = following(releases, time.strftime("%Y.%d.%m"))
    releases.insert(0, {"version": version, "es": notes[::2], "en": notes[1::2]})
    LIST.write_text(json.dumps(releases, indent=4, ensure_ascii=False) + "\n")
    print(f"""{version} está en releases.json. Para publicarla:
  git commit -m "release: {version}" releases.json
  git push origin HEAD:main""")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
