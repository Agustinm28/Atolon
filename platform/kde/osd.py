#!/usr/bin/env python3
"""Apaga los avisos de Plasma que reemplaza el indicador de volumen de Atolon.

Uso: osd.py on|off

on guarda lo que había y apaga los de volumen, silencio y micrófono; off los
devuelve. Los demás avisos de Plasma siguen igual.
"""
import fcntl
import json
import sys

sys.dont_write_bytecode = True
from colors import CONFIG, Failure, run  # noqa: E402

STATE = CONFIG / "atolon/osd.json"
PLACE = ("--file", "plasmaparc", "--group", "General", "--key")
KEYS = ("VolumeOsd", "MuteOsd", "MicrophoneSensitivityOsd")


def get(key):
    return run("kreadconfig6", *PLACE, key).strip()


def put(key, value):
    # Sin valor, quita la clave y vuelve el de fábrica.
    run("kwriteconfig6", "--notify", *PLACE, key, *([value] if value else ["--delete", ""]))


def main(args):
    if args not in (["on"], ["off"]):
        print(__doc__, file=sys.stderr)
        return 2
    STATE.parent.mkdir(parents=True, exist_ok=True)
    with open(STATE.with_suffix(".lock"), "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            saved = json.loads(STATE.read_text())
        except (OSError, ValueError):
            saved = {}
        active = saved.get("active") is True
        try:
            if args == ["on"] and not active:
                saved = {"active": True, "previous": {key: get(key) for key in KEYS}}
                # Antes de cambiar nada: si algo falla, se puede volver atrás.
                STATE.write_text(json.dumps(saved, indent=4) + "\n")
                for key in KEYS:
                    put(key, "false")
            elif args == ["off"] and active:
                for key in KEYS:
                    # Si se volvió a encender desde Plasma, queda como está.
                    if get(key) == "false":
                        put(key, saved.get("previous", {}).get(key, ""))
                STATE.write_text(json.dumps({"active": False, "previous": {}}, indent=4) + "\n")
        except (Failure, OSError) as problem:
            print(problem, file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
