import json
import unittest

from helpers import ROOT, Sandbox

DESIGN = ROOT / "services/design.py"
PRIVATE = {
    "theme": "glass", "accent": "#aba0e6", "language": "es",
    "bar": {"mode": "pill", "position": "left", "screens": ["DP-3"], "start": [], "center": ["launcher", "tasks"], "end": ["keyboard", "clock"]},
    "tasks": {"launchers": ["secreto.desktop"], "badges": False},
    "menu": {"icon": "/home/ana/foto.png", "columns": 5, "pinned": ["privada"]},
    "lock": {"wallpaper": "/home/ana/fondo.png"},
}


class Design(Sandbox):
    def setUp(self):
        super().setUp()
        self.config = self.home / "config/atolon/config.json"
        self.config.parent.mkdir(parents=True)
        self.config.write_text(json.dumps(PRIVATE))
        self.file = self.home / "design.json"

    def current(self):
        return json.loads(self.config.read_text())

    def take(self, **design):
        self.file.write_text(json.dumps({"atolon": 1, "theme": "sand", "tokens": {}, "settings": {}, **design}))
        return self.python(DESIGN, "import", self.file)

    def test_export_leaves_personal_data_out(self):
        self.assertEqual(self.python(DESIGN, "export", self.file).returncode, 0)
        text = self.file.read_text()
        for word in ("secreto", "privada", "/home", "DP-3", "language"):
            self.assertNotIn(word, text)
        settings = json.loads(text)["settings"]
        self.assertEqual((settings["accent"], settings["bar"]["position"], settings["bar"]["end"]), ("#aba0e6", "left", ["keyboard", "clock"]))

    def test_import_and_undo(self):
        self.assertEqual(self.take(settings={"bar": {"position": "top"}}).returncode, 0)
        self.assertEqual((self.current()["theme"], self.current()["bar"]["position"]), ("sand", "top"))
        self.assertEqual(self.current()["tasks"]["launchers"], ["secreto.desktop"])
        self.assertEqual(self.python(DESIGN, "undo").returncode, 0)
        self.assertEqual(self.current(), PRIVATE)

    def test_import_ignores_what_is_not_accepted(self):
        done = self.take(settings={"accent": "red; rm -rf", "bar": {"position": "middle", "thickness": 9999, "autohide": 1},
                                   "tasks": {"launchers": ["malo.desktop"]}, "menu": {"icon": "/etc/passwd"}, "otro": True})
        self.assertEqual(done.returncode, 0)
        self.assertEqual({**self.current(), "theme": "glass"}, PRIVATE)

    def test_colors_from_the_wallpaper(self):
        self.take(settings={"accent": "wallpaper", "color": "wallpaper"})
        self.assertEqual((self.current()["accent"], self.current()["color"]), ("wallpaper", "wallpaper"))
        self.take(settings={"accent": "wallpaper.png"})
        self.assertEqual(self.current()["accent"], "wallpaper")

    def test_a_module_cannot_be_in_two_places(self):
        self.take(settings={"bar": {"start": ["clock"], "center": ["tasks"], "end": ["clock"]}})
        self.assertEqual(self.current()["bar"]["center"], ["launcher", "tasks"])

    def test_import_rejects_other_files(self):
        for wrong in ({"atolon": 2}, {"theme": "../../x"}, {"theme": "no-existe"}):
            with self.subTest(wrong):
                self.assertEqual(self.take(**wrong).returncode, 1)
        self.file.write_text("no es json")
        self.assertEqual(self.python(DESIGN, "import", self.file).returncode, 1)
        self.assertEqual(self.current(), PRIVATE)


if __name__ == "__main__":
    unittest.main()
