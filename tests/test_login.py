import json
import unittest

from helpers import ROOT, Sandbox

LOGIN = ROOT / "platform/kde/login.py"
DATA = json.dumps({"look": {"fontFamily": "Inter", "accent": "#aba0e6"}, "clock": {}, "options": {"blur": True}, "texts": {}, "wallpaper": ""})


class Login(Sandbox):
    def setUp(self):
        super().setUp()
        self.root = self.home / "root"
        self.units = self.root / "etc/systemd/system"
        self.units.mkdir(parents=True)
        self.link = self.units / "display-manager.service"
        self.choose("plasmalogin.service")
        release = self.home / "os-release"
        release.write_text("ID=arch\n")
        (self.home / "run").mkdir()
        # Solo estos programas: los de este equipo, como un SDDM ya instalado, no cuentan.
        for name in ("sh", "cp", "rm", "mv", "mkdir", "find", "chmod", "cut", "sed", "grep", "basename", "readlink", "ln", "touch", "cat"):
            (self.bin / name).symlink_to(f"/usr/bin/{name}")
        self.env.update(PATH=str(self.bin), ATOLON_LOGIN_ROOT=str(self.root), ATOLON_OS_RELEASE=str(release))
        for name in ("fc-match", "pkexec", "getent", "runuser", "kreadconfig6", "kwriteconfig6", "qdbus6", "id"):
            self.fake(name, "echo 1000" if name == "id" else "exit 0")
        self.fake("pacman", f'mkdir -p "{self.root}/usr/share/sddm/themes"; printf "#!/bin/sh\\n" > "{self.bin}/sddm-greeter-qt6"; chmod 755 "{self.bin}/sddm-greeter-qt6"')
        self.fake("systemctl", f'if [ "$1" = enable ]; then ln -sfn "/usr/lib/systemd/system/$3" "{self.link}"; else echo inactive; fi')

    def choose(self, unit):
        self.link.unlink(missing_ok=True)
        self.link.symlink_to(f"/usr/lib/systemd/system/{unit}")

    def state(self):
        return json.loads((self.home / "config/atolon/login.json").read_text())

    def used(self):
        return self.link.readlink().name

    def files(self):
        return sorted(f.name for f in (self.root / "etc/sddm.conf.d").glob("*")) if (self.root / "etc/sddm.conf.d").is_dir() else []

    def test_sets_up_sddm_and_goes_back(self):
        self.python(LOGIN, "check", DATA)
        self.assertEqual([self.state()[key] for key in ("available", "installed", "system")], [False, False, "arch"])
        done = self.python(LOGIN, "on", DATA)
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.used(), "sddm.service")
        self.assertEqual([self.state()[key] for key in ("available", "installed", "enabled", "pending", "stale")], [True, True, True, True, False])
        self.assertIn("pacman -S --needed --noconfirm sddm", self.calls())
        setup = (self.root / "etc/sddm.conf.d/zz-atolon-setup.conf").read_text()
        self.assertTrue(setup.startswith("# Atolon: plasmalogin.service\n[General]\nDisplayServer=wayland\n"), setup)
        # Nada que toque la sesión abierta.
        self.assertFalse([call for call in self.calls() if call.startswith("systemctl") and ("start" in call or "stop" in call or "--now" in call)])

        # Actualizar el aspecto no vuelve a instalar ni olvida el anterior.
        self.python(LOGIN, "on", DATA)
        self.assertEqual(sum(call.startswith("pacman") for call in self.calls()), 1)
        self.assertEqual(self.python(LOGIN, "off").returncode, 0)
        self.assertEqual((self.used(), self.files(), self.state()["available"]), ("plasmalogin.service", [], False))
        self.assertFalse((self.root / "usr/share/sddm/themes/atolon").exists())

    def test_keeps_how_sddm_was_configured(self):
        folder = self.root / "usr/lib/sddm/sddm.conf.d"
        folder.mkdir(parents=True)
        (folder / "fedora.conf").write_text("[General]\nDisplayServer=wayland\n")
        self.python(LOGIN, "on", DATA)
        self.assertEqual((self.root / "etc/sddm.conf.d/zz-atolon-setup.conf").read_text(), "# Atolon: plasmalogin.service\n")

    def test_a_failure_keeps_the_login_screen(self):
        works = (self.bin / "pacman").read_text()
        self.fake("pacman", "exit 1")
        self.assertEqual(self.python(LOGIN, "on", DATA).returncode, 1)
        self.assertEqual((self.used(), self.files()), ("plasmalogin.service", []))
        self.assertTrue(self.state()["error"].startswith("No se pudo instalar SDDM"))
        (self.bin / "pacman").write_text(works)
        self.fake("systemctl", "exit 1")
        self.python(LOGIN, "on", DATA)
        self.assertEqual((self.used(), self.files(), self.state()["error"]), ("plasmalogin.service", [], "No se pudo activar SDDM"))

    def test_never_without_a_login_screen(self):
        self.python(LOGIN, "on", DATA)
        # El anterior se desinstaló.
        self.fake("systemctl", "exit 1")
        self.assertEqual(self.python(LOGIN, "off").returncode, 0)
        self.assertEqual((self.used(), self.files()), ("sddm.service", ["zz-atolon-setup.conf"]))

    def test_another_choice_is_respected(self):
        self.python(LOGIN, "on", DATA)
        self.choose("gdm.service")
        self.python(LOGIN, "off")
        self.assertEqual((self.used(), self.files()), ("gdm.service", []))

    def test_sddm_in_use_only_changes_the_theme(self):
        self.choose("sddm.service")
        (self.root / "usr/share/sddm/themes").mkdir(parents=True)
        self.fake("sddm-greeter-qt6")
        self.python(LOGIN, "on", DATA)
        self.assertEqual(self.files(), ["zz-atolon.conf"])
        self.python(LOGIN, "off")
        self.assertEqual((self.used(), self.files()), ("sddm.service", []))


if __name__ == "__main__":
    unittest.main()
