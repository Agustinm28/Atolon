#!/usr/bin/env python3
"""Apps que KWin deja sin frecuencia variable (FreeSync o G-Sync).

Uso: vrr.py list | add NOMBRE CLASE… | pick | remove REGLA

Son reglas de ventana de Plasma, las mismas que se ven en su configuración; list
incluye también las hechas ahí. pick espera a que se haga clic en una ventana.
KWin solo las respeta con la política automática. Responde con la lista en JSON.
"""
import json
import re
import subprocess
import sys
import uuid

sys.dont_write_bytecode = True
from colors import CONFIG, Failure, run  # noqa: E402

FILE = "kwinrulesrc"
# Con lo que una regla elige las ventanas; el resto es lo que les cambia.
MATCH = {"Description", "Enabled", "clientmachine", "clientmachinematch", "title", "titlematch", "types",
         "windowrole", "windowrolematch", "wmclass", "wmclasscomplete", "wmclassmatch", "tag", "tagmatch"}


def unescape(value):
    return re.sub(r"\\(.)", lambda m: {"s": " ", "n": "\n", "t": "\t", "r": "\r"}.get(m[1], m[1]), value)


def groups():
    found, group = {}, None
    try:
        lines = (CONFIG / FILE).read_text().splitlines()
    except FileNotFoundError:
        return found
    for line in lines:
        if head := re.fullmatch(r"\[([^\]]+)\]", line.strip()):
            group = found.setdefault(head[1], {})
        elif group is not None and "=" in line:
            key, value = line.split("=", 1)
            group[key.strip()] = unescape(value.strip())
    return found


def excluded():
    return [{"id": name, "text": rule.get("Description", ""), "class": rule["wmclass"],
             "match": int(rule.get("wmclassmatch", 0)), "whole": rule.get("wmclasscomplete") == "true"}
            for name, rule in groups().items()
            if rule.get("adaptivesync") == "false" and rule.get("adaptivesyncrule") == "2" and rule.get("wmclass")
            and rule.get("wmclassmatch", "0") != "0" and rule.get("Enabled") != "false"]


def write(group, key, value):
    run("kwriteconfig6", "--file", FILE, "--group", group, "--key", key, *(["--delete", ""] if value is None else [value]))


def order(names):
    write("General", "Order", ",".join(names) or None)


def reload():
    run("gdbus", "call", "--session", "--dest", "org.kde.KWin", "--object-path", "/KWin", "--method", "org.kde.KWin.reconfigure")


def add(name, *classes):
    classes = [c for c in dict.fromkeys(classes) if c]
    if not classes:
        raise Failure("La ventana no informa a qué app pertenece")
    pattern = "(?i)^(" + "|".join(re.sub(r"([^\w-])", r"\\\1", c) for c in classes) + ")$"
    if any(rule["class"] == pattern for rule in excluded()):
        return
    names = groups()
    listed = [n for n in names.get("General", {}).get("Order", "").split(",") if n in names]
    rule = str(uuid.uuid4())
    for key, value in (("Description", f"Sin VRR: {name}"), ("wmclass", pattern), ("wmclassmatch", "3"),
                       ("adaptivesync", "false"), ("adaptivesyncrule", "2")):
        write(rule, key, value)
    # Vale la primera regla que coincide: va antes que las demás.
    order([rule] + listed)
    reload()


def pick():
    done = subprocess.run(["gdbus", "call", "--session", "--timeout", "60", "--dest", "org.kde.KWin", "--object-path", "/KWin",
                           "--method", "org.kde.KWin.queryWindowInfo"], capture_output=True, text=True)
    # Falla si se cancela con Escape o el clic derecho.
    if done.returncode == 0 and (found := re.search(r"'resourceClass': <'([^']*)'>", done.stdout)):
        add(found[1], found[1])


def remove(name):
    rule = groups().get(name)
    if rule is None:
        return
    # Una regla que además hace otra cosa se conserva, sin esta parte.
    alone = not set(rule) - MATCH - {"adaptivesync", "adaptivesyncrule"}
    for key in rule if alone else ("adaptivesync", "adaptivesyncrule"):
        write(name, key, None)
    if alone:
        order([n for n in groups().get("General", {}).get("Order", "").split(",") if n and n != name])
    reload()


def main(args):
    actions = {"list": lambda: None, "add": add, "pick": pick, "remove": remove}
    if not args or args[0] not in actions or (args[0] == "add") != (len(args) > 2) or (args[0] == "remove") != (len(args) == 2):
        print(__doc__, file=sys.stderr)
        return 2
    error = ""
    try:
        actions[args[0]](*args[1:])
    except (Failure, OSError, subprocess.TimeoutExpired) as problem:
        error = str(problem)
    print(json.dumps({"rules": excluded(), "error": error}))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
