import json
import unittest

from helpers import ROOT, Sandbox

PLUGIN = ROOT / "platform/kde/plugin.py"
NAME = "wallpaper-engine-kde-plugin-git"
RECIPE = "pkgbase = x\\n\\tmakedepends = cmake>=3.22.1\\n\\tdepends = mpv\\n"


class Install(Sandbox):
    def on(self, system):
        file = self.home / "os-release"
        file.write_text(system)
        self.env["ATOLON_OS_RELEASE"] = str(file)

    def arch(self, missing="", build="true", admin="exit 0"):
        self.on("ID=cachyos\nID_LIKE=arch\n")
        self.fake("git", f'for last; do :; done; mkdir -p "$last"; printf "{RECIPE}" > "$last/.SRCINFO"')
        self.fake("pacman", f'printf "%s\\n" {missing}; exit 127')
        self.fake("makepkg", f'{build}; for i in 1 20 40; do echo "[$i/40] cc"; done; touch "$PKGDEST/{NAME}-1-1-x86_64.pkg.tar.zst" "$PKGDEST/{NAME}-debug-1-1-x86_64.pkg.tar.zst"')
        self.fake("pkexec", admin)

    def install(self):
        done = self.python(PLUGIN, "install")
        return done.returncode, json.loads((self.home / "config/atolon/plugin.json").read_text())

    def admin(self):
        return [call for call in self.calls() if call.startswith("pkexec")]

    def test_arch_asks_once_when_nothing_is_missing(self):
        self.arch()
        code, state = self.install()
        self.assertEqual((code, state["running"], state["progress"], state["error"]), (0, False, 100, ""))
        self.assertEqual(self.admin(), [f"pkexec pacman -U --noconfirm -- {self.home}/cache/atolon/plugin/{NAME}-1-1-x86_64.pkg.tar.zst"])
        self.assertFalse((self.home / "cache/atolon/plugin").exists())

    def test_arch_installs_what_is_missing(self):
        self.arch(missing="'cmake>=3.22.1' mpv")
        self.assertEqual(self.install()[0], 0)
        self.assertEqual(self.admin()[0], "pkexec pacman -S --needed --noconfirm --asdeps -- cmake mpv")

    def test_closing_the_password_prompt_is_not_an_error(self):
        self.arch(admin="exit 126")
        code, state = self.install()
        self.assertEqual((code, state["running"], state["progress"], state["error"]), (0, False, 0, ""))

    def test_a_failed_build_installs_nothing(self):
        self.arch(build="echo roto; exit 4")
        code, state = self.install()
        self.assertEqual((code, state["running"], state["error"]), (1, False, "No se pudo compilar el plugin"))
        self.assertEqual(self.admin(), [])
        self.assertIn("roto", (self.home / "cache/atolon/plugin.log").read_text())

    def test_fedora_builds_a_package(self):
        self.on("ID=fedora\n")
        self.fake("git", 'case "$1" in clone) for last; do :; done; mkdir -p "$last/rpm"; printf "BuildRequires: cmake >= 3.22.1\\nBuildRequires: a-devel b-devel\\n" > "$last/rpm/wek.spec";; *) echo abc123;; esac')
        self.fake("rpm", 'case "$*" in *b-devel) exit 1;; esac')
        self.fake("rpmbuild", f'echo "[ 50%] cc"; mkdir -p "{self.home}/cache/atolon/plugin/rpmbuild/RPMS/x86_64"; touch "{self.home}/cache/atolon/plugin/rpmbuild/RPMS/x86_64/w.rpm"')
        self.fake("dnf")
        self.fake("pkexec")
        code, state = self.install()
        self.assertEqual((code, state["progress"], state["error"]), (0, 100, ""))
        self.assertEqual(self.admin(), ["pkexec dnf install -y b-devel", f"pkexec dnf install -y {self.home}/cache/atolon/plugin/rpmbuild/RPMS/x86_64/w.rpm"])

    def test_other_systems_are_left_alone(self):
        self.on("ID=debian\n")
        self.fake("pkexec")
        code, state = self.install()
        self.assertEqual((code, state["running"]), (1, False))
        self.assertEqual(self.calls(), [])

    def test_an_interrupted_install_is_noticed(self):
        self.on("ID=debian\n")
        state = self.home / "config/atolon/plugin.json"
        state.parent.mkdir(parents=True)
        state.write_text('{"running": true, "step": "build", "progress": 60, "error": ""}')
        self.python(PLUGIN, "status")
        self.assertEqual(json.loads(state.read_text())["running"], False)


if __name__ == "__main__":
    unittest.main()
