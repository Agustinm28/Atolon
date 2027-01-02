import json
import unittest

from helpers import ROOT, Sandbox

STYLES = ROOT / "platform/kde/styles.py"
LOOK = ROOT / "platform/kde/look.py"
STYLE = json.dumps({"family": "Inter", "radius": 20, "radiusSmall": 10, "opacity": 80, "accent": "#ffaba0e6", "dark": True})
BEFORE = {"widgetStyle": "Breeze", "library": "org.kde.breeze", "theme": "Breeze"}
# Una receta que arma dos paquetes: los del segundo no hacen falta.
RECIPE = "pkgbase = x\\n\\tmakedepends = cmake5\\n\\tdepends = qt6\\npkgname = klassy\\npkgname = klassy-qt5\\n\\tdepends = klassy\\n\\tdepends = qt5-svg\\n"


class Styles(Sandbox):
    def setUp(self):
        super().setUp()
        file = self.home / "os-release"
        file.write_text("ID=arch\n")
        self.env["ATOLON_OS_RELEASE"] = str(file)
        self.plugins = self.home / "plugins"
        # Una clave por archivo, como si fueran los de Plasma.
        self.values = self.home / "values"
        self.values.mkdir()
        for key, value in BEFORE.items():
            (self.values / key).write_text(value)
        self.fake("kreadconfig6", f'for last; do :; done; cat "{self.values}/$last" 2>/dev/null; exit 0')
        self.fake("kwriteconfig6", f'''key=; while [ $# -gt 0 ]; do case "$1" in --key) key=$2; shift;; --file|--group) shift;; --notify) ;; --delete) rm -f "{self.values}/$key"; exit;; *) printf %s "$1" > "{self.values}/$key";; esac; shift; done''')
        for name in ("gdbus", "fc-list", "qdbus6"):
            self.fake(name)

    def arch(self, build="true", admin="true"):
        self.fake("git", f'for last; do :; done; mkdir -p "$last"; printf "{RECIPE}" > "$last/.SRCINFO"')
        self.fake("pacman", f'case "$1" in -T) echo "cmake5>=2"; exit 127;; -Qq) cat "{self.home}/packages";; esac')
        (self.home / "packages").write_text("glibc\n")
        self.fake("makepkg", f'''{build}; name=$(basename "$PWD"); echo "[ 90%] cc"; echo "[ 10%] cc"
for made in $name $name-debug $name-qt5; do touch "$PKGDEST/$made-1-1-x86_64.pkg.tar.zst"; done''')
        self.fake("pkexec", f'''{admin}; case "$*" in *" -S "*) echo cmake5 >> "{self.home}/packages";; *)
mkdir -p "{self.plugins}/styles" "{self.plugins}/org.kde.kdecoration3"
case "$*" in *darkly-1*) touch "{self.plugins}/styles/darkly6.so";; esac
case "$*" in *klassy-1*) touch "{self.plugins}/org.kde.kdecoration3/org.kde.klassy.so";; esac;; esac''')

    def python(self, script, *args):
        # Los plugins de este equipo no cuentan.
        folder = self.home / "kde"
        if not folder.exists():
            folder.mkdir()
            for file in (ROOT / "platform/kde").glob("*.py"):
                text = file.read_text()
                if file.name == "styles.py":
                    text = text.replace('Path(base) for base in ("/usr/lib/qt6/plugins", "/usr/lib64/qt6/plugins", "/usr/lib/x86_64-linux-gnu/qt6/plugins")', f'Path("{self.plugins}")')
                (folder / file.name).write_text(text)
        return super().python(folder / script.name, *args)

    def now(self):
        return {key: (self.values / key).read_text() for key in BEFORE}

    def state(self, name):
        return json.loads((self.home / f"config/atolon/{name}.json").read_text())

    def admin(self):
        return [call for call in self.calls() if call.startswith("pkexec")]

    def test_installs_uses_and_turns_on(self):
        self.arch()
        done = self.python(STYLES, "install", "shape", STYLE)
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.now(), {"widgetStyle": "Darkly", "library": "org.kde.klassy", "theme": "Klassy"})
        self.assertTrue(self.state("look")["shape"])
        self.assertEqual((self.state("styles")["running"], self.state("styles")["progress"], self.state("styles")["part"]), (False, 100, "shape"))
        # La contraseña se pide dos veces y lo que hizo falta para compilar se quita.
        needs, install = self.admin()
        self.assertEqual(needs, "pkexec pacman -S --needed --noconfirm --asdeps -- cmake5")
        work = self.home / "cache/atolon/styles"
        self.assertTrue(install.endswith(f"atolon 2 {work}/klassy/klassy-1-1-x86_64.pkg.tar.zst {work}/darkly/darkly-1-1-x86_64.pkg.tar.zst cmake5"), install)
        self.assertFalse(work.exists())

        # Al apagar todo vuelve lo que había, y al encenderlo se usa de nuevo.
        self.assertEqual(self.python(LOOK, "off").returncode, 0)
        self.assertEqual(self.now(), BEFORE)
        self.python(LOOK, "on", STYLE)
        self.assertEqual(self.now()["library"], "org.kde.klassy")

    def test_only_what_is_missing(self):
        self.arch()
        self.python(STYLES, "install", "opacity", STYLE)
        self.assertEqual(self.now(), {**BEFORE, "widgetStyle": "Darkly"})
        count = len(self.admin())
        # Ya está: la segunda vez no instala nada.
        (self.values / "widgetStyle").write_text("Breeze")
        self.python(STYLES, "install", "opacity", STYLE)
        self.assertEqual((len(self.admin()), self.now()["widgetStyle"]), (count, "Darkly"))

    def test_no_window_border_when_hovering_its_buttons(self):
        self.arch()
        border = self.values / "ColorizeWindowOutlineWithButton"
        # Alcanza con usar Klassy, aunque Atolon no siga las barras de título.
        self.python(STYLES, "install", "shape", STYLE)
        self.assertEqual(border.read_text(), "false")
        self.python(LOOK, "off")
        self.assertFalse(border.exists())

        # Quien ya las seguía con una versión anterior lo recibe al actualizar.
        self.python(LOOK, "adopt", STYLE, "header")
        border.unlink()
        file = self.home / "config/atolon/look.json"
        old = json.loads(file.read_text())
        for kind in ("applied", "previous"):
            old[kind]["header"] = [item for item in old[kind]["header"] if item[2] != border.name]
        file.write_text(json.dumps(old))
        self.python(LOOK, "update", STYLE)
        self.assertEqual(border.read_text(), "false")
        self.assertTrue(self.state("look")["header"])

    def test_another_choice_is_respected(self):
        self.arch()
        self.python(STYLES, "install", "header", STYLE)
        (self.values / "library").write_text("org.kde.kwin.aurorae")
        self.python(LOOK, "off")
        self.assertEqual(self.now()["library"], "org.kde.kwin.aurorae")

    def test_nothing_changes_if_it_fails_or_is_cancelled(self):
        self.arch(build="exit 4")
        self.assertEqual(self.python(STYLES, "install", "header", STYLE).returncode, 1)
        self.assertEqual(self.state("styles")["error"], "No se pudo compilar: Klassy")
        self.arch(admin="exit 126")
        self.assertEqual(self.python(STYLES, "install", "header", STYLE).returncode, 0)
        self.assertEqual(self.state("styles")["error"], "")
        self.assertEqual(self.now(), BEFORE)
        self.assertFalse((self.home / "config/atolon/look.json").exists())

    def test_fedora_uses_copr(self):
        (self.home / "os-release").write_text("ID=fedora\n")
        self.fake("dnf")
        self.fake("pkexec")
        self.python(STYLES, "install", "shape", STYLE)
        self.assertTrue(self.admin()[0].endswith("atolon errornointernet/klassy deltacopy/darkly"))


if __name__ == "__main__":
    unittest.main()
