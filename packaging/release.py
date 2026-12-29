#!/usr/bin/env python3
"""Prepara una versión nueva con lo que se anotó en CHANGELOG.md.

Uso: release.py "novedad en español" "la misma en inglés" [otra "in English" …]
     release.py --check | --notes

Le pone número a la parte [Unreleased] de CHANGELOG.md, que es el texto del Release
en GitHub, y agrega a releases.json las novedades cortas, que son las que muestra
Atolon. El número es año.mes.día.N; N vuelve a 1 cada día. No publica nada: eso lo
hace GitHub Actions cuando el pull request entra a main. --check comprueba los dos
archivos y muestra la versión más nueva, y --notes, el texto de su Release.
"""
import datetime
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LIST = ROOT / "releases.json"
LOG = ROOT / "CHANGELOG.md"
REPOSITORY = "https://github.com/Agustinm28/Atolon"
PENDING = "Unreleased"
SUMMARY, DETAILS = "# What’s Changed", "# Changelog"
SECTIONS = ["### Fixes", "### New", "##### Improvements"]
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


# --- CHANGELOG.md -------------------------------------------------------------

def blocks(log):
    """El texto de cada versión, por número, en el orden del archivo."""
    parts = re.split(r"^#### \[(.+)\] ####$", log, flags=re.M)
    if parts[0].strip():
        raise ValueError("CHANGELOG.md: hay texto antes de la primera versión")
    names = parts[1::2]
    if len(set(names)) < len(names):
        raise ValueError("CHANGELOG.md: hay una versión repetida")
    return dict(zip(names, (text.strip() for text in parts[2::2])))


def sections(name, text):
    """El resumen y los cambios de cada sección. Las secciones pueden estar vacías."""
    if not text.startswith(SUMMARY + "\n") or text.count(f"\n{DETAILS}") != 1:
        raise ValueError(f"CHANGELOG.md: a [{name}] le falta «{SUMMARY}» o «{DETAILS}»")
    summary, details = text.removeprefix(SUMMARY).split(f"\n{DETAILS}")
    parts = re.split(r"^(#+ .+)$", details, flags=re.M)
    titles = [title.strip() for title in parts[1::2]]
    if parts[0].strip() or titles != [s for s in SECTIONS if s in titles]:
        raise ValueError(f"CHANGELOG.md: las secciones de [{name}] son, en este orden: {', '.join(SECTIONS)}")
    return summary.strip(), dict(zip(titles, (part.strip() for part in parts[2::2])))


def compose(summary, changes):
    return "\n\n".join([SUMMARY, summary, DETAILS, *(f"{title}\n\n{text}" for title, text in changes.items() if text)])


def finished(name, text):
    """El texto listo para publicar: con resumen, algún cambio y sin secciones vacías."""
    summary, changes = sections(name, text)
    if not summary or not any(changes.values()):
        raise ValueError(f"CHANGELOG.md: a [{name}] le falta el resumen o los cambios")
    return compose(summary, changes)


def check_log(log, releases):
    found = blocks(log)
    if list(found) != [PENDING, *(r["version"] for r in releases)]:
        raise ValueError(f"CHANGELOG.md: tiene que empezar con [{PENDING}] y seguir con las versiones de releases.json")
    for name, text in found.items():
        (sections if name == PENDING else finished)(name, text)
    return found


def rename(log, version):
    """[Unreleased] pasa a ser la versión, y queda una parte nueva para lo que sigue."""
    found = blocks(log)
    done = finished(PENDING, found.pop(PENDING, ""))
    empty = "\n\n".join([SUMMARY, DETAILS, *SECTIONS])
    return "\n".join(f"#### [{name}] ####\n\n{text}\n" for name, text in {PENDING: empty, version: done, **found}.items())


def notes_for(releases, log):
    text = blocks(log)[releases[0]["version"]]
    if len(releases) > 1:
        text += f"\n\n**Full Changelog**: {REPOSITORY}/compare/{releases[1]['version']}...{releases[0]['version']}"
    return text


def main(notes):
    releases, log = json.loads(LIST.read_text()), LOG.read_text()
    if notes in (["--check"], ["--notes"]):
        try:
            newest = check(releases)
            check_log(log, releases)
        except (ValueError, KeyError, TypeError) as problem:
            print(problem, file=sys.stderr)
            return 1
        print(newest["version"] if notes == ["--check"] else notes_for(releases, log))
        return 0
    if not notes or len(notes) % 2 or not all(n.strip() for n in notes):
        print(__doc__, file=sys.stderr)
        return 2
    version = following(releases, datetime.date.today())
    try:
        log = rename(log, version)
    except ValueError as problem:
        print(problem, file=sys.stderr)
        return 1
    releases.insert(0, {"version": version, "es": notes[::2], "en": notes[1::2]})
    LOG.write_text(log)
    LIST.write_text(json.dumps(releases, indent=4, ensure_ascii=False) + "\n")
    print(f"""{version} está en CHANGELOG.md y en releases.json. Para publicarla:
  git commit -m "release: {version}" CHANGELOG.md releases.json
  git push origin develop
  y un pull request a main: {REPOSITORY}/compare/main...develop""")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
