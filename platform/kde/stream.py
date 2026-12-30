#!/usr/bin/env python3
"""Pasa a otra salida un sonido que no deja cambiarla: stream.py SONIDO SALIDA.

Algunas apps, como los fondos animados de Plasma, marcan su sonido como fijo y
PulseAudio rechaza el cambio. Acá se conecta a la otra salida en PipeWire. Los dos
números son los de PulseAudio, que en PipeWire son el object.serial.
"""
import json
import subprocess
import sys


def plan(objects, stream, sink):
    """Qué conexiones agregar, como (origen, destino), y cuáles quitar."""
    def kind(name):
        return [o for o in objects if o.get("type") == "PipeWire:Interface:" + name]

    def props(item):
        return (item.get("info") or {}).get("props") or {}

    def ports(serial, side):
        node = next((o["id"] for o in kind("Node") if str(props(o).get("object.serial")) == str(serial)), None)
        found = [p for p in kind("Port") if node is not None and props(p).get("node.id") == node
                 and props(p).get("port.direction") == side and not props(p).get("port.monitor")]
        return sorted(found, key=lambda p: props(p).get("port.id", 0))

    outs, ins = ports(stream, "out"), ports(sink, "in")
    if not outs or not ins:
        return [], []
    channel = {props(p).get("audio.channel"): p["id"] for p in ins}
    wanted = []
    for index, out in enumerate(outs):
        name = props(out).get("audio.channel")
        if len(outs) == 1:
            # Un solo canal se escucha en todos los altavoces.
            wanted += [(out["id"], p["id"]) for p in ins]
        else:
            wanted.append((out["id"], channel.get(name, ins[index % len(ins)]["id"])))
    mine = {p["id"] for p in outs}
    now = {(o["info"]["output-port-id"], o["info"]["input-port-id"]): o["id"]
           for o in kind("Link") if (o.get("info") or {}).get("output-port-id") in mine}
    return [w for w in wanted if w not in now], [link for pair, link in now.items() if pair not in wanted]


def main(stream, sink):
    dump = subprocess.run(["pw-dump"], capture_output=True, text=True, timeout=10, check=True)
    add, drop = plan(json.loads(dump.stdout), stream, sink)
    if not add and not drop:
        return 1
    # Primero lo nuevo: sin ninguna conexión, PipeWire puede cerrar el sonido.
    for source, target in add:
        subprocess.run(["pw-link", str(source), str(target)], timeout=10, check=True)
    for link in drop:
        subprocess.run(["pw-link", "-d", str(link)], timeout=10, check=True)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1], sys.argv[2]))
    except (OSError, subprocess.SubprocessError, ValueError) as error:
        sys.exit(str(error))
