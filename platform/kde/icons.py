"""Tema de íconos de Atolon: carpetas y lugares con el color de acento.

Todo lo demás se hereda del tema de íconos que ya estaba elegido. KDE reemplaza el
color de las clases ColorScheme-* por el del esquema en uso; las demás apps usan el
que queda escrito en el archivo.
"""
import json
from pathlib import Path

NAME = "Atolon"
SHAPES = Path(__file__).parent / "icons.json"
# Desde este tamaño la carpeta se dibuja llena; más chica, es un ícono de línea.
LARGE = 33


def svg(size, accent, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}">'
            f'<defs><style type="text/css" id="current-color-scheme">.ColorScheme-Accent{{color:{accent};}}</style></defs>{body}</svg>\n')


def small(path, accent):
    return svg(24, accent, f'<path class="ColorScheme-Accent" style="fill:currentColor" d="{path}"/>')


def large(path, accent, light):
    # Solapa, frente y símbolo. Las sombras van con opacidad para que el conjunto
    # siga siendo de un solo color, sea cual sea el acento.
    back = "M6 17a6 6 0 0 1 6-6h11.5a6 6 0 0 1 4.2 1.8L31 16h21a6 6 0 0 1 6 6v25a6 6 0 0 1-6 6H12a6 6 0 0 1-6-6z"
    front = "M6 27a6 6 0 0 1 6-6h40a6 6 0 0 1 6 6v20a6 6 0 0 1-6 6H12a6 6 0 0 1-6-6z"
    body = (f'<path class="ColorScheme-Accent" style="fill:currentColor" d="{back}"/>'
            f'<path style="fill:#000;fill-opacity:.28" d="{back}"/>'
            f'<path class="ColorScheme-Accent" style="fill:currentColor" d="{front}"/>'
            '<path style="fill:#fff;fill-opacity:.22" d="M6 27a6 6 0 0 1 6-6h40a6 6 0 0 1 6 6v1a6 6 0 0 0-6-6H12a6 6 0 0 0-6 6z"/>')
    if path:
        tone = "fill:#000;fill-opacity:.5" if light else "fill:#fff;fill-opacity:.85"
        body += f'<path transform="translate(22 27) scale(.8333)" style="{tone}" d="{path}"/>'
    return svg(64, accent, body)


def files(base, accent, light):
    shapes = json.loads(SHAPES.read_text())
    line, solid = shapes["line"], shapes["solid"]
    pick = lambda symbol: solid[symbol[1:]] if symbol[0] == "*" else line[symbol]
    out = {"index.theme": f"""[Icon Theme]
Name={NAME}
Comment=Carpetas y lugares con el color de acento de Atolon
Inherits={base},breeze,hicolor
FollowsColorScheme=true
Directories=small,small@2x,large,large@2x

""" + "".join(f"""[{name}{suffix}]
Size={size}
Context=Places
Type=Scalable
MinSize={least}
MaxSize={most}
Scale={scale}

""" for name, size, least, most in (("small", 22, 8, LARGE - 1), ("large", 64, LARGE, 512)) for suffix, scale in (("", 1), ("@2x", 2)))}
    for name, symbol in {**shapes["small"], **shapes["places"]}.items():
        out[f"small/{name}.svg"] = small(pick(symbol), accent)
    for name, symbol in shapes["places"].items():
        out[f"large/{name}.svg"] = large(solid.get(symbol), accent, light)
    return out


def build(target, base, accent, light):
    """Escribe el tema; devuelve si cambió algo."""
    wanted = files(base, accent, light)
    try:
        if len(list(target.glob("[sl]*[!x]/*.svg"))) == len(wanted) - 1 \
                and all((target / name).read_text() == text for name, text in wanted.items()):
            return False
    except OSError:
        pass
    # Se cambia archivo por archivo: si el tema faltara un instante, las apps que lo
    # lean justo ahí se quedarían con los íconos de reserva.
    for name, text in wanted.items():
        path = target / name
        path.parent.mkdir(parents=True, exist_ok=True)
        fresh = path.with_name(f".{path.name}.new")
        fresh.write_text(text)
        fresh.replace(path)
    for path in target.glob("[sl]*[!x]/*.svg"):
        if str(path.relative_to(target)) not in wanted:
            path.unlink()
    for name in ("small", "large"):
        link = target / f"{name}@2x"
        if not link.is_symlink():
            link.symlink_to(name)
    return True
