#!/usr/bin/env python3
"""Arma settings/search.json, lo que encuentra el buscador de la configuración.

Lee los títulos y las descripciones de las páginas, así que hay que volver a
usarlo al agregar o cambiar una opción. Con --check solo avisa si quedó viejo.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
INDEX = ROOT / "settings/search.json"
TEXT = r'(?:I18n\.tr\(("(?:[^"\\\n]|\\.)*")\)|("(?:[^"\\\n]|\\.)+"))'
TOKEN = re.compile(r'''//[^\n]*|/\*.*?\*/
    |^\s*title:\s*''' + TEXT + r'''[ ]*(?=\n)
    |^\s*\w+:\s*\{\s*title:\s*''' + TEXT + r''',\s*icon:[^\n]*
    |(?<=\{[ ])title:\s*''' + TEXT + r'''(?:;\s*note:\s*I18n\.tr\(("(?:[^"\\\n]|\\.)*")\))?(?=\s*[;}\n])
    |^\s*(note:[^\n]*(?:\n\s*[?:|][^\n]*)*)
    |"(?:[^"\\\n]|\\.)*"
    |(?:\b([A-Z]\w*)\s*)?(\{)|(\})''', re.X | re.M | re.S)
# Avisos, que no son opciones.
SKIP = {"LiveNotes", "WelcomeView"}
NOTICES = {"Hay cambios sin aplicar"}


def read(name, page, group="", tab="", seen=()):
    """Las opciones de un archivo, en el orden en que se ven."""
    stack, found = [], []

    def add(title, notes=(), where=None):
        found.append({"title": title, "group": where if where is not None else above(), "notes": list(notes)})

    def above(skip=0):
        for item in reversed(stack[:len(stack) - skip]):
            if item.get("title"):
                return item["title"]
        return group

    text = (ROOT / f"settings/{name}.qml").read_text()
    for token in TOKEN.finditer(text):
        tr, plain, row_tr, row_plain, line_tr, line_plain, line_note, note, kind, opens, closes = token.groups()
        if tr or plain or line_tr or line_plain:
            stack[-1]["title"] = json.loads(tr or plain or line_tr or line_plain)
            if line_note:
                stack[-1]["notes"].append(json.loads(line_note))
            if not stack[-1]["kind"].endswith(("Dialog", "InfoRow")):
                stack[-1]["entry"] = len(found)
                add(stack[-1]["title"], stack[-1]["notes"], above(1))
        elif row_tr or row_plain:
            add(json.loads(row_tr or row_plain))
        elif note:
            notes = [json.loads(t) for t in re.findall(r'I18n\.tr\(("(?:[^"\\\n]|\\.)*")\)', note)]
            # Una descripción de una sola línea puede abrir y cerrar llaves, siempre a pares.
            stack[-1]["notes"].extend(notes)
            if "entry" in stack[-1]:
                found[stack[-1]["entry"]]["notes"] = list(stack[-1]["notes"])
        elif opens:
            stack.append({"kind": kind or "", "notes": []})
            if kind and kind not in SKIP and kind not in seen and (ROOT / f"settings/{kind}.qml").is_file():
                found.extend(read(kind, page, above(), tab, (*seen, name)))
        elif closes:
            stack.pop()
    if stack:
        sys.exit(f"settings/{name}.qml: llaves sin cerrar")
    return found


def pages():
    ids = re.findall(r'\{ id: "(\w+)"', (ROOT / "config/SettingsPages.qml").read_text())
    view = (ROOT / "settings/SettingsView.qml").read_text()
    for page in ids:
        yield page, re.search(rf"Component \{{ id: {page}; (\w+) \{{\}} \}}", view)[1]


def build():
    entries = []

    def extend(page, items, **more):
        for item in items:
            entry = {"page": page, **item, **more}
            same = next((e for e in entries if (e["page"], e["title"], e["group"]) == (page, item["title"], item["group"])), None)
            if same:
                same["notes"] += [n for n in item["notes"] if n not in same["notes"]]
            elif item["title"] not in NOTICES:
                entries.append(entry)

    for page, name in pages():
        extend(page, read(name, page))
    # El menú de los fondos animados: lo del fondo en uso y lo general.
    live = read("LiveOptions", "look")
    first = next(i for i, e in enumerate(live) if e["title"] == "Pausa")
    for tab, name, items in (("paper", "Este fondo", live[:first]), ("general", "Todos los fondos", live[first:])):
        extend("look", [{**e, "group": e["group"] or name} for e in items], tab=tab)
    return "[\n" + ",\n".join("  " + json.dumps(e, ensure_ascii=False) for e in entries) + "\n]\n"


if __name__ == "__main__":
    text = build()
    if sys.argv[1:] == ["--check"]:
        if not INDEX.is_file() or INDEX.read_text() != text:
            sys.exit("settings/search.json quedó viejo: python3 packaging/search.py")
    else:
        INDEX.write_text(text)
        print(f"{text.count(chr(10)) - 2} opciones")
