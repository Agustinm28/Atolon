"""Copias de un video en menor resolución, para que decodificarlo gaste menos.

El original es de Steam y no se toca. Cada copia queda en una carpeta con el nombre
del fondo, como la espera el plugin, y al lado se anota de dónde salió.
"""
import hashlib
import json
import math
import os
import re
import shutil
import subprocess
import time
from fractions import Fraction
from pathlib import Path

from colors import CONFIG, DATA, Failure, run

COPIES = Path(DATA) / "atolon/live"
STATE = CONFIG / "atolon/live-copy.json"
SIZES = ("original", "screen", "1440", "1080")
# Sube cuando cambia la calidad: las copias anteriores se rehacen al elegir un fondo o su resolución.
QUALITY = 2
# Por debajo de esto la diferencia no paga la conversión.
WORTH = 0.9


def available():
    return bool(shutil.which("ffmpeg") and shutil.which("ffprobe"))


def save(**state):
    STATE.parent.mkdir(parents=True, exist_ok=True)
    # Atolon lo vigila: se escribe sin reemplazar el archivo.
    STATE.write_text(json.dumps({"running": False, "progress": 0, "error": "", **state}) + "\n")


def origin(path):
    """La carpeta del fondo original, si es una copia."""
    if not path.is_relative_to(COPIES) or path == COPIES:
        return None
    try:
        return json.loads((COPIES / path.relative_to(COPIES).parts[0] / "original.json").read_text())["folder"]
    except (OSError, ValueError, KeyError, TypeError):
        return ""


def probe(file):
    """Ancho, alto, duración y formato del sonido."""
    data = json.loads(run("ffprobe", "-v", "error", "-show_entries", "stream=codec_type,codec_name,width,height,avg_frame_rate:format=duration", "-of", "json", f"file:{file}"))
    video = next(s for s in data["streams"] if s.get("codec_type") == "video" and s.get("width"))
    try:
        rate = float(Fraction(video.get("avg_frame_rate", "0")))
    except (ValueError, ZeroDivisionError):
        rate = 0
    return {"width": video["width"], "height": video["height"], "rate": rate or 30, "duration": float(data["format"].get("duration") or 0),
            "sound": next((s.get("codec_name", "") for s in data["streams"] if s.get("codec_type") == "audio"), None)}


def goal(size, video, screen):
    """El tamaño de la copia; nada si alcanza con el original. Cubre la pantalla y nunca agranda."""
    if size == "original" or size == "screen" and not screen:
        return None
    width, height = video["width"], video["height"]
    box = screen if size == "screen" else (int(size) * 16 / 9, int(size))
    if size != "screen" and height > width:
        box = box[::-1]
    scale = max(box[0] / width, box[1] / height)
    if scale > WORTH:
        return None
    return tuple(math.ceil(side * scale / 2 - 0.01) * 2 for side in (width, height))


def place(folder, file, size):
    about = file.stat()
    name = hashlib.sha256(f"{file}\n{about.st_mtime_ns}\n{about.st_size}\n{QUALITY}".encode()).hexdigest()[:16]
    return COPIES / name / Path(folder).name / f"{size[0]}x{size[1]}.mp4"


def ways(video, size):
    """Las formas de convertirlo, de la más liviana a la que anda en cualquier PC."""
    width, height = size
    # Lo que ocuparía un video de esa resolución bien comprimido.
    rate = f"{max(2000, int(width * height * video['rate'] * 0.1 / 1000))}k"
    for card in sorted(Path("/dev/dri").glob("renderD*")):
        yield (["-hwaccel", "vaapi", "-hwaccel_output_format", "vaapi", "-vaapi_device", str(card)],
               ["-vf", f"scale_vaapi={width}:{height}:format=nv12", "-c:v", "h264_vaapi", "-qp", "17"])
    yield ["-hwaccel", "cuda"], ["-vf", f"scale={width}:{height},format=yuv420p", "-c:v", "h264_nvenc", "-cq", "21"]
    threads = ["-threads", str(max(1, (os.cpu_count() or 2) // 2))]
    yield threads, ["-vf", f"scale={width}:{height},format=yuv420p", "-c:v", "libx264", "-preset", "veryfast", "-crf", "19", *threads]
    yield threads, ["-vf", f"scale={width}:{height},format=yuv420p", "-c:v", "libopenh264", "-b:v", rate, *threads]


def convert(command, duration, wanted):
    """Falso si dejó de hacer falta; con un error, avisa."""
    with subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, preexec_fn=lambda: os.nice(10)) as work:
        shown, asked = 0, time.monotonic()
        for line in work.stdout:
            found = re.match(r"out_time_us=(\d+)", line)
            if found and duration:
                now = min(99, int(int(found[1]) / 10000 / duration))
                if now != shown:
                    shown = now
                    save(running=True, progress=now)
            if time.monotonic() - asked > 1:
                asked = time.monotonic()
                if not wanted():
                    work.kill()
                    return False
    if work.returncode:
        raise Failure("No se pudo convertir el video")
    return True


def make(folder, file, size, wanted):
    video, copy = probe(file), place(folder, file, size)
    if shutil.disk_usage(Path(DATA) if Path(DATA).is_dir() else Path.home()).free < file.stat().st_size + 2**30:
        raise Failure("No hay lugar en el disco para la copia")
    copy.parent.mkdir(parents=True, exist_ok=True)
    (copy.parent.parent / "original.json").write_text(json.dumps({"folder": str(folder)}))
    new = copy.with_name("nueva.mp4")
    sound = [] if video["sound"] is None else ["-map", "0:a:0", "-c:a", *(["copy"] if video["sound"] == "aac" else ["aac", "-b:a", "192k"])]
    save(running=True)
    try:
        for before, after in ways(video, size):
            try:
                if not convert(["ffmpeg", "-v", "error", "-nostdin", "-y", "-progress", "pipe:1", *before, "-i", f"file:{file}",
                                "-map", "0:v:0", *after, *sound, "-movflags", "+faststart", f"file:{new}"], video["duration"], wanted):
                    return False
                made = probe(new)
                # Algunas placas aceptan el pedido y dejan el video cortado.
                if (made["width"], made["height"]) == tuple(size) and made["duration"] > video["duration"] - 1:
                    new.replace(copy)
                    return True
            except (Failure, StopIteration, ValueError, KeyError):
                continue
        raise Failure("No se pudo convertir el video")
    finally:
        new.unlink(missing_ok=True)
        save()


def clean(used):
    """Borra las que no usa nadie."""
    for copy in COPIES.glob("*/*/*.mp4"):
        if str(copy) not in used:
            copy.unlink()
    for folder in COPIES.glob("*"):
        if folder.is_dir() and not any(folder.glob("*/*.mp4")):
            shutil.rmtree(folder)
