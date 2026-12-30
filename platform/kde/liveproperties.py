"""Las opciones que define el autor de un fondo de Wallpaper Engine, en su project.json.

Las condiciones que muestran u ocultan cada una las escribió otra persona: se
interpretan acá, con lo poco que usan, en vez de ejecutarlas.
"""
import html
import json
import re

# Los que se pueden cambiar; los grupos solo ordenan.
KINDS = {"bool", "slider", "color", "combo", "group"}
TOKEN = re.compile(r"""\s*(?:(\d+(?:\.\d+)?)|"([^"]*)"|'([^']*)'|([A-Za-z_]\w*(?:\.\w+)*)|(&&|\|\||[=!]==?|[<>]=?|!|\(|\)|-))""")


def clean(text, key):
    text = str(text or "")
    if text.startswith("ui_browse_properties_"):
        return text.removeprefix("ui_browse_properties_").replace("_", " ").capitalize()
    # Suelen venir con etiquetas HTML y marcas invisibles para correrlas de lugar.
    text = html.unescape(re.sub(r"<[^>]*>", " ", text))
    return re.sub(r"[\s\u200e\u200f\u200b]+", " ", text).strip()[:120] or key


def number(value):
    """Como compara JavaScript: "2" es igual a 2, y verdadero, a 1."""
    try:
        return float(value)
    except (TypeError, ValueError):
        return None


def same(a, b):
    x, y = number(a), number(b)
    return x == y if x is not None and y is not None else str(a) == str(b)


class Condition:
    def __init__(self, text, values):
        self.values, self.parts, at = values, [], 0
        text = text.strip()
        while at < len(text):
            found = TOKEN.match(text, at)
            if not found:
                raise ValueError(text)
            self.parts.append(found)
            at = found.end()

    def peek(self):
        return self.parts[0][5] if self.parts else None

    def take(self, *wanted):
        if self.peek() in wanted and self.peek():
            return self.parts.pop(0)[5]
        return None

    def solve(self):
        value = self.either()
        if self.parts:
            raise ValueError("sobra texto")
        return self.true(value)

    @staticmethod
    def true(value):
        return bool(value) and value != 0

    def either(self):
        value = self.both()
        while self.take("||"):
            other = self.both()
            value = self.true(value) or self.true(other)
        return value

    def both(self):
        value = self.compare()
        while self.take("&&"):
            other = self.compare()
            value = self.true(value) and self.true(other)
        return value

    def compare(self):
        value = self.single()
        while sign := self.take("==", "===", "!=", "!==", "<", ">", "<=", ">="):
            other = self.single()
            if sign[0] in "=!":
                value = same(value, other) == (sign[0] == "=")
            else:
                a, b = number(value), number(other)
                value = a is not None and b is not None and {"<": a < b, ">": a > b, "<=": a <= b, ">=": a >= b}[sign]
        return value

    def single(self, depth=0):
        if self.take("!"):
            return not self.true(self.single())
        if self.take("-"):
            return -(number(self.single()) or 0)
        if self.take("("):
            value = self.either()
            if not self.take(")"):
                raise ValueError("falta cerrar")
            return value
        if not self.parts or self.parts[0][5]:
            raise ValueError("falta un valor")
        found = self.parts.pop(0)
        if found[1]:
            return float(found[1])
        if found[2] is not None or found[3] is not None:
            return found[2] if found[2] is not None else found[3]
        name = found[4]
        if name in ("true", "false"):
            return name == "true"
        name = name.removesuffix(".value")
        if name not in self.values:
            raise ValueError(name)
        return self.values[name]


def shown(text, values):
    if not isinstance(text, str) or not text.strip():
        return True
    try:
        return Condition(text, values).solve()
    except (ValueError, RecursionError):
        # Si no se entiende, mejor que esté.
        return True


def read(path):
    data = json.loads((path / "project.json").read_text(encoding="utf-8-sig"))
    found = (data.get("general") or {}).get("properties") or {}
    return {key: item for key, item in found.items() if isinstance(item, dict)} if isinstance(found, dict) else {}


def limits(item):
    low, high = number(item.get("min")), number(item.get("max"))
    low, high = low if low is not None else 0, high if high is not None else 100
    whole = all(value is None or value.is_integer() for value in (low, high, number(item.get("value")), number(item.get("step"))))
    step = number(item.get("step")) or (1 if whole else (high - low) / 100)
    return low, max(high, low + step), step


def color(value):
    """De "r g b", con cada uno de 0 a 1, a #rrggbb."""
    parts = [number(part) for part in str(value).split()]
    if len(parts) >= 3 and None not in parts:
        return "#" + "".join(f"{round(max(0, min(1, part)) * 255):02x}" for part in parts[:3])
    return value if re.fullmatch(r"#[0-9a-fA-F]{6}", str(value)) else "#ffffff"


def describe(path, saved):
    items = read(path)
    values = {key: saved.get(key, item.get("value")) for key, item in items.items()}
    found = []
    for key, item in sorted(items.items(), key=lambda pair: number(pair[1].get("order")) or 0):
        kind = item.get("type")
        if kind not in KINDS or not shown(item.get("condition"), values):
            continue
        entry = {"key": key, "type": kind, "text": clean(item.get("text"), key), "value": values[key]}
        if kind == "slider":
            entry["from"], entry["to"], entry["step"] = limits(item)
            entry["value"] = number(values[key]) or 0
        elif kind == "color":
            entry["value"] = color(values[key])
        elif kind == "bool":
            entry["value"] = bool(values[key])
        elif kind == "combo":
            entry["options"] = [{"value": option["value"], "text": clean(option.get("label"), str(option["value"]))}
                                for option in item.get("options") or [] if isinstance(option, dict) and "value" in option]
        found.append(entry)
    return found


def accepts(path, key, value):
    item = read(path).get(key) or {}
    kind = item.get("type")
    if kind == "bool":
        return isinstance(value, bool)
    if kind == "slider":
        low, high, _ = limits(item)
        return isinstance(value, (int, float)) and not isinstance(value, bool) and low <= value <= high
    if kind == "color":
        return isinstance(value, str) and bool(re.fullmatch(r"[01]\.\d+ [01]\.\d+ [01]\.\d+", value))
    if kind == "combo":
        return any(isinstance(option, dict) and option.get("value") == value for option in item.get("options") or [])
    return False
