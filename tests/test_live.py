import json
import os
import unittest

from helpers import ROOT, Sandbox

LIVE = ROOT / "platform/kde/live.py"
PLUGIN = "com.github.catsout.wallpaperEngineKde"


class Live(Sandbox):
    def setUp(self):
        super().setUp()
        # El plugin puede estar instalado en esta PC.
        self.env["XDG_DATA_DIRS"] = str(self.home / "share")
        self.steam = self.home / ".local/share/Steam/steamapps"
        self.paper(self.steam, "10", {"title": "Lluvia", "type": "Video", "file": "a b#1.mp4", "preview": "p.jpg"})

    def paper(self, library, name, project):
        folder = library / "workshop/content/431960" / name
        folder.mkdir(parents=True)
        (folder / "p.jpg").write_bytes(b"1")
        (folder / "project.json").write_text(json.dumps(project))
        return folder

    def install(self):
        folder = self.home / "data/plasma/wallpapers" / PLUGIN
        folder.mkdir(parents=True)
        (folder / "metadata.json").write_text("{}")

    def info(self):
        done = self.python(LIVE, "info")
        self.assertEqual(done.returncode, 0, done.stderr)
        return json.loads(done.stdout)

    def test_without_the_plugin(self):
        self.fake("busctl", "exit 1")
        info = self.info()
        self.assertEqual((info["installed"], info["wallpapers"]), (False, []))

    def test_every_library_is_listed(self):
        self.install()
        self.fake("busctl", "exit 1")
        other = self.home / "disco"
        self.paper(other / "steamapps", "20", {"title": "Bosque", "type": "scene", "file": "scene.json"})
        (self.steam / "libraryfolders.vdf").write_text(f'"libraryfolders" {{ "0" {{ "path" "{self.steam.parent}" }} "1" {{ "path" "{other}" }} }}')
        self.assertEqual([p["title"] for p in self.info()["wallpapers"]], ["Bosque", "Lluvia"])

    def test_broken_projects_are_skipped(self):
        self.install()
        self.fake("busctl", "exit 1")
        self.paper(self.steam, "30", {"title": "Afuera", "type": "video", "file": "../../../x.mp4"})
        self.paper(self.steam, "31", {"title": "App", "type": "application", "file": "x.exe"})
        self.paper(self.steam, "32", ["nada"])
        self.assertEqual([p["title"] for p in self.info()["wallpapers"]], ["Lluvia"])

    def test_what_they_can_be_sorted_by(self):
        self.install()
        self.fake("busctl", "exit 1")
        folder = self.paper(self.steam, "40", {"title": "Bosque", "type": "web", "file": "x.html", "tags": ["Nature", 3]})
        (folder / "sub").mkdir()
        (folder / "sub/x").write_bytes(b"1" * 5000)
        os.utime(folder, (1000, 1000))
        first, second = self.info()["wallpapers"]
        self.assertEqual((first["title"], first["added"], first["tags"]), ("Bosque", 1000, ["Nature"]))
        self.assertGreater(first["size"], 5000)
        self.assertEqual(second["tags"], [])
        self.assertGreater(second["added"], 1000)

    def test_the_one_in_use(self):
        self.install()
        folder = self.steam / "workshop/content/431960/10"
        for start in ("file:", "file://"):
            reply = json.dumps({"data": [{"wallpaperPlugin": {"data": PLUGIN}, "WallpaperSource": {"data": f"{start}{folder}/a%20b%231.mp4+video"}}]})
            self.fake("busctl", f"""case "$*" in *"u 0") echo '{reply}';; *) echo '{{"data":[{{}}]}}';; esac""")
            info = self.info()
            self.assertEqual((info["active"], info["wallpaper"]), (True, str(folder)))

    def screens(self, *values):
        """Un Plasma con esas pantallas; las llamadas quedan anotadas."""
        cases = "".join(f"""*"wallpaper u {n}") echo '{json.dumps({"data": [{k: {"data": v} for k, v in {"wallpaperPlugin": PLUGIN, **one}.items()}]})}';; """ for n, one in enumerate(values))
        self.fake("busctl", f"""case "$*" in {cases}*) echo '{{"data":[{{}}]}}';; esac""")
        self.fake("gdbus")

    def changes(self):
        return [call.split(PLUGIN)[1] for call in self.calls() if "setWallpaper" in call]

    def test_options_reach_every_screen(self):
        self.install()
        self.screens({"PauseMode": 0, "MuteAudio": True}, {"PauseMode": 4, "MuteAudio": True})
        options = self.info()["options"]
        self.assertEqual((options["PauseMode"], options["MuteAudio"]), (None, True))
        for option, value in (("PauseMode", "5"), ("MuteAudio", "false"), ("Speed", "1.5")):
            self.assertEqual(self.python(LIVE, "set", option, value).returncode, 0)
        # El sonido, en una sola: en las dos haría eco.
        self.assertEqual(self.changes(), [" 1 PauseMode i 5 0", " 1 PauseMode i 5 1", " 1 MuteAudio b false 0", " 1 MuteAudio b true 1",
                                          " 2 Speed d 1.5 PerOptChanged i 1 0", " 2 Speed d 1.5 PerOptChanged i 1 1"])
        for option, value in (("PauseMode", "9"), ("PauseMode", "true"), ("otra", "1"), ("Fps", "-3"), ("MouseInput", "1"),
                              ("MpvHwdec", '"rm"'), ("FollowSteamUser", '"nadie"'), ("FilterStr", '"2x"')):
            self.assertEqual(self.python(LIVE, "set", option, value).returncode, 1, option)

    def test_one_screen_alone(self):
        self.install()
        folder = self.steam / "workshop/content/431960/10"
        other = self.paper(self.steam, "11", {"title": "Mar", "type": "video", "file": "m.mp4"})
        self.screens({"WallpaperSource": f"file:{folder}/a.mp4+video", "PauseMode": 1, "MuteAudio": True},
                     {"WallpaperSource": f"file:{other}/m.mp4+video", "PauseMode": 1, "MuteAudio": True})
        outputs = [{"name": name, "enabled": True, "connected": True, "priority": n, "size": {"width": 1920, "height": 1080}} for name, n in (("HDMI", 2), ("DP", 1))]
        self.fake("kscreen-doctor", f"echo '{json.dumps({'outputs': outputs})}'")
        info = self.info()
        self.assertEqual((info["wallpaper"], [(s["name"], s["wallpaper"]) for s in info["screens"]]), ("", [("DP", str(folder)), ("HDMI", str(other))]))
        self.assertEqual(json.loads(self.python(LIVE, "paper").stdout), None)
        self.assertEqual(json.loads(self.python(LIVE, "--screen", "1", "paper").stdout)["title"], "Mar")
        for args in (("set", "PauseMode", "5"), ("set", "MuteAudio", "false"), ("set", "Size", '"original"')):
            self.assertEqual(self.python(LIVE, "--screen", "1", *args).returncode, 0)
        self.assertEqual(self.changes(), [" 1 PauseMode i 5 1", " 1 MuteAudio b false 1"])
        self.assertEqual(self.python(LIVE, "--screen", "2", "set", "PauseMode", "5").returncode, 1)

    def test_shared_between_screens(self):
        self.install()
        folder = self.steam / "workshop/content/431960/10"
        self.screens({"WallpaperSource": f"file://{folder}/a.mp4+video", "SwitchTimer": 30, "PauseMode": 4})
        shared = self.home / "config/wekde/global.json"
        self.assertEqual(self.python(LIVE, "set", "Shared", "true").returncode, 0)
        saved = json.loads(shared.read_text())
        self.assertEqual((saved["enabled"], saved["SwitchTimer"], "PauseMode" in saved), (True, 30, False))
        self.python(LIVE, "set", "SwitchTimer", "45")
        self.python(LIVE, "set", "MuteAll", "true")
        info = self.info()
        self.assertEqual((info["options"]["SwitchTimer"], info["shared"], info["muteAll"]), (45, True, True))
        self.assertEqual(sum("GlobalConfigChanged" in call for call in self.calls()), 3)

    def test_options_of_one_wallpaper(self):
        self.install()
        folder = self.paper(self.steam, "40", {"title": "Reloj", "type": "scene", "file": "s.json", "general": {"properties": {
            "luz": {"type": "slider", "min": 0, "max": 2, "step": 0.5, "value": 1, "order": 2, "text": "<b>Luz</b>&nbsp;"},
            "tono": {"type": "color", "value": "1 0 0.5", "order": 1, "text": "Tono"},
            "hora": {"type": "combo", "options": [{"label": "12", "value": "0"}, {"label": "24", "value": "1"}], "value": "0", "order": 3},
            "extra": {"type": "bool", "value": True, "order": 4, "condition": "hora.value == 1 && !(luz.value > 1)"},
            "nota": {"type": "text", "text": "hola", "order": 5}}}})
        self.screens({"WallpaperSource": f"file://{folder}/s.json+scene", "PerOptChanged": 7})
        paper = lambda: json.loads(self.python(LIVE, "paper").stdout)
        self.assertEqual([(p["key"], p["text"], p["value"]) for p in paper()["properties"]],
                         [("tono", "Tono", "#ff0080"), ("luz", "Luz", 1), ("hora", "hora", "0")])
        file = self.home / "config/wekde/wallpaper/40.json"
        file.parent.mkdir(parents=True)
        file.write_text('{"otra": 1}')
        for args in (("own", "volume", "30"), ("property", "hora", '"1"'), ("property", "tono", '"0.000 1.000 0.000"')):
            self.assertEqual(self.python(LIVE, *args).returncode, 0)
        self.assertEqual(json.loads(file.read_text()), {"otra": 1, "volume": 30, "user_props": {"hora": "1", "tono": "0.000 1.000 0.000"}})
        # El plugin se entera por esta cuenta.
        self.assertEqual(self.changes(), [" 1 PerOptChanged i 8 0"] * 3)
        found = {p["key"]: p["value"] for p in paper()["properties"]}
        self.assertEqual((found["extra"], found["tono"], paper()["own"]["volume"]), (True, "#00ff00", 30))
        for args in (("own", "volume", "101"), ("own", "otra", "1"), ("property", "hora", '"9"'), ("property", "luz", "3"), ("property", "nada", "1")):
            self.assertEqual(self.python(LIVE, *args).returncode, 1)
        self.python(LIVE, "reset", "properties")
        self.python(LIVE, "reset", "own")
        self.assertEqual(json.loads(file.read_text()), {"otra": 1})

    def test_filters_and_favorites(self):
        self.install()
        code = self.home / "data/plasma/wallpapers" / PLUGIN / "contents/ui/Common.qml"
        code.parent.mkdir(parents=True)
        code.write_text("""ListElement { text: "Favorite"; type:"favor"; key:"favor"; def: 0}
        ListElement { text: "TYPE";  type:"_nocheck"; key:"";  def: 1}
        ListElement { text: "Scene"; type:"type"; key:"scene"; def: 1}""")
        folder = self.steam / "workshop/content/431960/10"
        self.screens({"WallpaperSource": f"file://{folder}/a.mp4+video", "FilterStr": ""})
        self.assertEqual([f["on"] for f in self.info()["filters"]], [False, True, True])
        self.assertEqual(self.python(LIVE, "filter", "2", "false").returncode, 0)
        self.assertEqual(self.python(LIVE, "filter", "9", "false").returncode, 1)
        self.assertEqual(self.python(LIVE, "favorite", "true").returncode, 0)
        self.assertEqual(self.changes(), [" 1 FilterStr s 010 0", " 1 CustomConf s eyJmYXZvciI6IFsiMTAiXX0= 0"])

    def test_paths_in_the_home_folder(self):
        # Plasma las guarda con $HOME; sin resolverlas no se podría volver al fondo anterior.
        file = self.home / "config/plasma-org.kde.plasma.desktop-appletsrc"
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(f"""[Containments][7]
wallpaperplugin={PLUGIN}

[Containments][7][Wallpaper][{PLUGIN}][General]
WallpaperSource[$e]=file:$HOME/a$$b.mp4+video

[Containments][7][Wallpaper][org.kde.image][General]
Image[$e]=file://$HOME/fondo.png
""")
        done = self.python("-c", f"import sys, json; sys.path.insert(0, {str(LIVE.parent)!r}); import live; print(json.dumps([live.containments(), live.still()]))")
        self.assertEqual(done.returncode, 0, done.stderr)
        found, still = json.loads(done.stdout)
        self.assertEqual(found["7"]["WallpaperSource"], f"file:{self.home}/a$b.mp4+video")
        self.assertEqual(still, f"file://{self.home}/fondo.png")

    def test_nothing_changes_without_the_plugin(self):
        self.fake("busctl")
        self.assertEqual(self.python(LIVE, "choose", self.steam / "workshop/content/431960/10").returncode, 1)
        self.assertEqual(self.calls(), [])

    def test_smaller_copies(self):
        code = f"""import sys; sys.path.insert(0, {str(LIVE.parent)!r})
import livecopies as c
from pathlib import Path
big, tall = {{"width": 3840, "height": 2160}}, {{"width": 2160, "height": 3840}}
print([c.goal("original", big, (2560, 1440)), c.goal("screen", big, (2560, 1440)), c.goal("screen", big, None), c.goal("1080", big, None),
       c.goal("1080", tall, None), c.goal("1440", {{"width": 1920, "height": 1080}}, None), c.goal("screen", big, (1080, 1920)), c.goal("screen", big, (3440, 1440))])
video = Path.home() / "v.mp4"; video.write_bytes(b"1")
used, unused = c.place("/x/10", video, (1920, 1080)), c.place("/x/10", video, (2560, 1440))
for copy in (used, unused):
    copy.parent.mkdir(parents=True, exist_ok=True); copy.write_bytes(b"1")
(used.parent.parent / "original.json").write_text('{{"folder": "/x/10"}}')
import live
print([live.folder(live.address(used, "video")), used.parent.name])
c.clean({{str(used)}}); print([used.exists(), unused.exists()])
c.clean(set()); print([video.exists(), list(c.COPIES.iterdir())])"""
        done = self.python("-c", code)
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(done.stdout.splitlines(), [
            "[None, (2560, 1440), None, (1920, 1080), (1080, 1920), None, (3414, 1920), (3440, 1936)]",
            "['/x/10', '10']", "[True, False]", "[True, []]"])


if __name__ == "__main__":
    unittest.main()
