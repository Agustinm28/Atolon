#!/usr/bin/env python3
"""Reproduce un sonido del sistema por su nombre: sound.py dialog-warning-auth

Usa libcanberra, como Plasma: sigue el tema de sonidos y el volumen de los avisos, y no
suena si los sonidos del sistema están apagados.
"""
import ctypes
import subprocess
import sys
import threading


def setting(key, default):
    try:
        found = subprocess.run(["kreadconfig6", "--file", "kdeglobals", "--group", "Sounds", "--key", key, "--default", default],
                               capture_output=True, text=True, timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        return default
    return found.stdout.strip() or default


def play(name, theme):
    lib = ctypes.CDLL("libcanberra.so.0")
    done = threading.Event()
    finished = ctypes.CFUNCTYPE(None, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_int, ctypes.c_void_p)(lambda *_: done.set())
    context, values = ctypes.c_void_p(), ctypes.c_void_p()
    if lib.ca_context_create(ctypes.byref(context)) or lib.ca_proplist_create(ctypes.byref(values)):
        return 1
    for key, value in (("event.id", name), ("media.role", "event"), ("application.name", "Atolon"), ("canberra.xdg-theme.name", theme)):
        lib.ca_proplist_sets(values, key.encode(), value.encode())
    problem = lib.ca_context_play_full(context, ctypes.c_uint32(1), values, finished, None)
    # Cerrarse antes cortaría el sonido.
    if not problem:
        done.wait(8)
    lib.ca_proplist_destroy(values)
    lib.ca_context_destroy(context)
    return 1 if problem else 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    if setting("Enable", "true").lower() == "false":
        sys.exit(0)
    sys.exit(play(sys.argv[1], setting("Theme", "ocean")))
