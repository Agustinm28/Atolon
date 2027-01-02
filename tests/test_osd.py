import json
import unittest

from helpers import ROOT, Sandbox

OSD = ROOT / "platform/kde/osd.py"
KEYS = ("VolumeOsd", "MuteOsd", "MicrophoneSensitivityOsd")


class Osd(Sandbox):
    def setUp(self):
        super().setUp()
        # Una clave por archivo, como si fuera plasmaparc.
        self.values = self.home / "values"
        self.values.mkdir()
        self.fake("kreadconfig6", f'for last; do :; done; cat "{self.values}/$last" 2>/dev/null; exit 0')
        self.fake("kwriteconfig6", f'''for last; do before=$key; key=$last; done
case "$*" in *--delete*) set -- $*; rm -f "{self.values}/$7";; *) printf %s "$last" > "{self.values}/$before";; esac''')

    def now(self):
        return {key: (self.values / key).read_text() if (self.values / key).exists() else "" for key in KEYS}

    def run_osd(self, what):
        done = self.python(OSD, what)
        self.assertEqual(done.returncode, 0, done.stderr)

    def test_goes_back_to_what_was_there(self):
        (self.values / "MuteOsd").write_text("false")
        before = self.now()
        self.run_osd("on")
        self.assertEqual(set(self.now().values()), {"false"})
        # Repetirlo no pisa lo guardado.
        self.run_osd("on")
        self.run_osd("off")
        self.assertEqual(self.now(), before)
        self.assertFalse(json.loads((self.home / "config/atolon/osd.json").read_text())["active"])

    def test_respects_a_later_change(self):
        self.run_osd("on")
        (self.values / "VolumeOsd").write_text("true")
        self.run_osd("on")
        self.assertEqual(self.now()["VolumeOsd"], "true")
        self.run_osd("off")
        self.assertEqual(self.now(), {"VolumeOsd": "true", "MuteOsd": "", "MicrophoneSensitivityOsd": ""})

    def test_nothing_to_give_back(self):
        self.run_osd("off")
        self.assertEqual(self.calls(), [])


if __name__ == "__main__":
    unittest.main()
