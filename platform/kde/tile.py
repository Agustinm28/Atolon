#!/usr/bin/env python3
"""Lleva una ventana a una parte de su pantalla.

Uso: tile.py VENTANA X Y ANCHO ALTO SEPARACIÓN

La zona va en fracciones de 0 a 1 del espacio libre; la separación, en píxeles.

En Wayland solo KWin mueve ventanas: se le pasa un script que se descarga al
terminar.
"""
import json
import os
import re
import sys
import tempfile
import uuid

sys.dont_write_bytecode = True
from colors import Failure, run  # noqa: E402

SCRIPT = """
const [id, x, y, w, h, gap] = %s;
const window = workspace.windowList().find(o => String(o.internalId).replace(/[{}]/g, "") === id);
if (window && window.moveable) {
    if (window.fullScreen)
        window.fullScreen = false;
    if (window.maximizeMode)
        window.setMaximize(false, false);
    window.tile = null;
    const area = workspace.clientArea(KWin.MaximizeArea, window);
    // Redondear los bordes, y no el ancho, evita huecos entre vecinas.
    // La separación va entera contra el borde y repartida entre dos vecinas.
    const start = at => at < 0.01 ? gap : Math.ceil(gap / 2);
    const end = at => at > 0.99 ? gap : Math.floor(gap / 2);
    const left = Math.round(area.x + area.width * x) + start(x), top = Math.round(area.y + area.height * y) + start(y);
    const right = Math.round(area.x + area.width * (x + w)) - end(x + w), bottom = Math.round(area.y + area.height * (y + h)) - end(y + h);
    window.frameGeometry = { x: left, y: top, width: right - left, height: bottom - top };
    workspace.activeWindow = window;
}
"""


def call(path, method, *args):
    return run("gdbus", "call", "--session", "--dest", "org.kde.KWin", "--object-path", path, "--method", method, *args)


def main(args):
    if len(args) != 6:
        print(__doc__, file=sys.stderr)
        return 2
    values = [args[0].strip("{}")] + [float(a) for a in args[1:]]
    name = f"atolon-tile-{uuid.uuid4().hex}"
    with tempfile.NamedTemporaryFile("w", suffix=".js", dir=os.environ.get("XDG_RUNTIME_DIR")) as file:
        file.write(SCRIPT % json.dumps(values))
        file.flush()
        try:
            number = re.search(r"-?\d+", call("/Scripting", "org.kde.kwin.Scripting.loadScript", file.name, name))[0]
            call(f"/Scripting/Script{number}", "org.kde.kwin.Script.run")
        except Failure as problem:
            print(problem, file=sys.stderr)
            return 1
        finally:
            call("/Scripting", "org.kde.kwin.Scripting.unloadScript", name)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
