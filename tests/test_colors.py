import json

from helpers import ROOT, Sandbox

COLORS = ROOT / "platform/kde/colors.py"
SCHEME = """[Colors:Selection]
BackgroundNormal=61,174,233

[Colors:Window]
BackgroundNormal={}
ForegroundNormal={}
"""


class Plasma(Sandbox):
    def setUp(self):
        super().setUp()
        self.env["XDG_DATA_DIRS"] = str(self.home / "system")
        folder = self.home / "system/color-schemes"
        folder.mkdir(parents=True)
        (folder / "Day.colors").write_text(SCHEME.format("239,240,241", "35,38,41"))
        (folder / "Night.colors").write_text(SCHEME.format("32,35,38", "252,252,252"))

    def colors(self, scheme="", accent=""):
        self.fake("kreadconfig6", f'case "$*" in *AccentColor*) echo "{accent}" ;; *) echo "{scheme}" ;; esac')
        done = self.python(COLORS, "plasma")
        self.assertEqual(done.returncode, 0, done.stderr)
        found = json.loads((self.home / "config/atolon/plasma.json").read_text())
        return found["accent"], found["color"], found["dark"]

    def test_scheme_and_accent(self):
        self.assertEqual(self.colors("Day"), ("#3daee9", "#eff0f1", False))
        self.assertEqual(self.colors("Night"), ("#3daee9", "#202326", True))
        self.assertEqual(self.colors("Night", "0,170,80"), ("#00aa50", "#202326", True))
        self.assertEqual(self.colors("Night", "#ff00aa50"), ("#00aa50", "#202326", True))

    def test_unknown(self):
        self.assertEqual(self.colors("Gone"), ("", "", True))
        self.assertEqual(self.colors("../Day"), ("", "", True))
        self.assertEqual(self.colors("Atolon", "999,0,0"), ("", "", True))

    def test_keeps_the_ones_before_atolon(self):
        """Con las apps en los colores de Atolon, valen los guardados; y leerlos no toca nada."""
        state = self.home / "config/atolon/colors.json"
        state.parent.mkdir(parents=True)
        state.write_text(json.dumps({"active": True, "previous": {"scheme": "Day", "AccentColor": "0,170,80"}}))
        before = state.read_text()
        self.assertEqual(self.colors("Atolon", "1,2,3"), ("#00aa50", "#eff0f1", False))
        self.assertEqual(state.read_text(), before)
        self.assertFalse([c for c in self.calls() if "write" in c or "apply" in c])
