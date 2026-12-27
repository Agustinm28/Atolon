#!/usr/bin/env python3
"""Genera platform/kde/icons.json con los trazos de Material Symbols (Apache 2.0).

Solo hace falta para agregar o cambiar íconos. Necesita python-fonttools y la fuente.
"""
import json
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

FONT = "/usr/share/fonts/TTF/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
# Símbolo: nombres de carpetas y lugares que lo usan.
PLACES = {
    "folder": "folder inode-directory stock_folder",
    "folder_open": "folder-open",
    "home": "user-home folder-home",
    "desktop_windows": "user-desktop folder-desktop desktop",
    "description": "folder-documents folder-document folder-text folder-txt",
    "download": "folder-download folder-downloads",
    "music_note": "folder-music folder-sound library-music",
    "image": "folder-pictures folder-picture folder-images folder-image folder-photo",
    "movie": "folder-videos folder-video",
    "lan": "folder-network network-workgroup folder-remote",
    "group": "folder-publicshare folder-public",
    "draft": "folder-templates",
    "code": "folder-development folder-git folder-github folder-script folder-html folder_html folder-java folder-build",
    "star": "folder-favorites folder-bookmark favorites",
    "cloud": "folder-cloud folder-dropbox folder-gdrive folder-google-drive folder-onedrive folder-owncloud folder-nextcloud",
    "lock": "folder-locked folder-encrypted",
    "lock_open": "folder-unlocked folder-decrypted",
    "mail": "folder-mail",
    "history": "folder-recent",
    "sports_esports": "folder-games folder-steam",
    "menu_book": "folder-book folder-comic",
    "print": "folder-print",
    "database": "folder-database",
    "folder_zip": "folder-tar",
    "notes": "folder-notes",
}
# Solo en los tamaños chicos, como los del panel lateral.
SMALL = {
    "delete": "user-trash",
    "*delete": "user-trash-full",
    "history": "document-open-recent",
    "schedule": "folder-open-recent",
    "dns": "network-server folder-root",
    "hard_drive": "drive-harddisk drive-harddisk-root drive-harddisk-solidstate drive-harddisk-encrypted drive-partition",
    "usb": "drive-removable-media drive-removable-media-usb drive-harddisk-usb media-removable",
    "sd_card": "media-flash media-flash-sd-mmc media-flash-sd",
    "album": "drive-optical media-optical media-optical-audio media-optical-data media-optical-video",
    "smartphone": "phone smartphone",
}
def ligatures(font):
    """Nombre de cada símbolo, como se escribe, y el glifo que muestra."""
    letters = {glyph: chr(code) for code, glyph in font.getBestCmap().items() if code < 128}
    found = {}
    for lookup in font["GSUB"].table.LookupList.Lookup:
        for table in lookup.SubTable:
            table = getattr(table, "ExtSubTable", table)
            for first, options in getattr(table, "ligatures", {}).items():
                for option in options:
                    found["".join(letters.get(g, "?") for g in [first, *option.Component])] = option.LigGlyph
    return found


def paths(fill, names):
    font = instantiateVariableFont(TTFont(FONT), {"FILL": fill, "GRAD": 0, "opsz": 24, "wght": 400})
    glyphs, known = font.getGlyphSet(), ligatures(font)
    scale = 24 / font["head"].unitsPerEm
    found = {}
    for name in names:
        pen = SVGPathPen(glyphs, ntos=lambda v: f"{v:.2f}".rstrip("0").rstrip("."))
        glyphs[known[name]].draw(TransformPen(pen, (scale, 0, 0, -scale, 0, 24)))
        found[name] = pen.getCommands()
    return found


line = paths(0, [n for n in {**PLACES, **SMALL} if n[0] != "*"])
solid = paths(1, [n.lstrip("*") for n in list(PLACES) + ["*delete"] if not n.startswith("folder")])
out = {"places": {}, "small": {}, "line": line, "solid": solid}
for symbol, names in PLACES.items():
    out["places"].update(dict.fromkeys(names.split(), symbol))
for symbol, names in SMALL.items():
    out["small"].update(dict.fromkeys(names.split(), symbol))
target = Path(__file__).parent.parent / "platform/kde/icons.json"
target.write_text(json.dumps(out, indent=1, sort_keys=True) + "\n")
print(target, target.stat().st_size, "bytes")
