#!/usr/bin/env python3
"""Prepara una versión nueva: la agrega a releases.json con sus novedades.

Uso: release.py "novedad en español" "la misma en inglés" [otra "in English" …]
     release.py --check | --notes

El número es año.mes.día.N; N vuelve a 1 cada día. No publica nada: eso lo hace
GitHub Actions cuando el cambio llega a main. --check comprueba la lista y muestra
la versión más nueva, y --notes, sus novedades en Markdown: los usa Actions.
"""
import datetime
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LIST = ROOT / "releases.json"
sys.path.insert(0, str(ROOT / "services"))
from update import Failure, order  # noqa: E402


def following(releases, today):
    dates = [order(r["version"]) for r in releases]
    used = [number for *date, number in dates if datetime.date(*date) == today]
    return f"{today:%Y.%m.%d}.{max(used, default=0) + 1}"


def check(releases):
    """La primera tiene que ser la más nueva, sin repetir, con fechas y novedades."""
    dates = []
    for release in releases:
        try:
            *date, number = order(release["version"])
            dates.append((datetime.date(*date), number))
        except (Failure, ValueError):
            number = 0
        if number < 1:
            raise ValueError(f"número no válido: {release['version']}")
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
    version = following(releases, datetime.date.today())
    releases.insert(0, {"version": version, "es": notes[::2], "en": notes[1::2]})
    LIST.write_text(json.dumps(releases, indent=4, ensure_ascii=False) + "\n")
    print(f"""{version} está en releases.json. Para publicarla:
  git commit -m "release: {version}" releases.json
  git push origin HEAD:main""")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
