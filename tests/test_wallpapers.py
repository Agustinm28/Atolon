import json
import unittest
from pathlib import Path

from helpers import ROOT, Sandbox

LOOK = ROOT / "platform/kde/look.py"
FOLDER = ROOT / "assets/wallpapers"


class Wallpapers(Sandbox):
    def listed(self):
        done = self.python("-c", f"import sys, json; sys.path.insert(0, {str(LOOK.parent)!r}); import look; print(json.dumps(look.wallpapers()))")
        self.assertEqual(done.returncode, 0, done.stderr)
        return [p for p in json.loads(done.stdout) if p.get("own")]

    def test_every_file_is_listed(self):
        self.assertEqual({Path(p["value"]) for p in self.listed()}, set(FOLDER.iterdir()))
        for file in FOLDER.iterdir():
            self.assertEqual(file.read_bytes()[:3], b"\xff\xd8\xff", f"{file.name} no es un JPEG")

    def test_choosing_one_keeps_a_copy(self):
        self.fake("plasma-apply-wallpaperimage")
        before = len(self.listed())
        done = self.python(LOOK, "wallpaper", FOLDER / "atolon-dunes.jpg")
        self.assertEqual(done.returncode, 0, done.stderr)
        copy = self.home / "data/wallpapers/atolon-dunes.jpg"
        self.assertEqual(copy.read_bytes(), (FOLDER / "atolon-dunes.jpg").read_bytes())
        self.assertEqual(self.calls(), [f"plasma-apply-wallpaperimage {copy}"])
        # La copia reemplaza a la original en la lista: no aparece dos veces.
        after = [p["value"] for p in self.listed()]
        self.assertEqual(len(after), before)
        self.assertIn(str(copy), after)
        self.assertEqual(self.python(LOOK, "wallpaper", copy).returncode, 0)

    def test_a_missing_file_is_an_error(self):
        self.fake("plasma-apply-wallpaperimage")
        self.assertEqual(self.python(LOOK, "wallpaper", self.home / "no.png").returncode, 1)
        self.assertEqual(self.calls(), [])

    def plasma(self, plugin, image):
        reply = json.dumps({"data": [{"wallpaperPlugin": {"data": plugin}, "Image": {"data": str(image)}}]})
        self.fake("busctl", f"echo '{reply}'")
        done = self.python(LOOK, "picture")
        self.assertEqual(done.returncode, 0, done.stderr)
        return done.stdout.strip()

    def test_picture_in_use(self):
        file = FOLDER / "atolon-dunes.jpg"
        self.assertEqual(self.plasma("org.kde.image", file.as_uri()), str(file))
        self.assertEqual(self.plasma("org.kde.image", self.home / "no.png"), "")
        images = self.home / "Paper/contents/images"
        images.mkdir(parents=True)
        (images / "1x1.png").write_bytes(b"1")
        (images / "2x2.png").write_bytes(b"22")
        self.assertEqual(self.plasma("org.kde.image", f"file://{self.home}/Paper/"), str(images / "2x2.png"))
        # De estos no se sabe qué imagen se ve.
        for plugin in ("org.kde.color", "org.kde.slideshow", "video"):
            self.assertEqual(self.plasma(plugin, file.as_uri()), "")

    def test_no_answer_is_not_an_empty_picture(self):
        self.fake("busctl", "exit 1")
        self.assertEqual(self.python(LOOK, "picture").returncode, 1)


if __name__ == "__main__":
    unittest.main()
