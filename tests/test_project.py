"""Listas que tienen que coincidir entre archivos."""
import json
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

from helpers import ROOT

import design


def read(path):
    return (ROOT / path).read_text()


def keys(text):
    return set(re.findall(r"\w+", text))


class Modules(unittest.TestCase):
    def test_every_module_is_registered_everywhere(self):
        registry = keys(re.search(r"registry: \(\{(.+?)\}\)", read("bar/Section.qml"))[1])
        page = set(re.findall(r"^        (\w+): \{ title:", read("settings/ModulesPage.qml"), re.M))
        self.assertEqual(registry, page)
        for module in registry:
            self.assertTrue(design.MODULES([module]), f"services/design.py no conoce {module}")
        used = re.findall(r'property list<string> (?:start|center|end): \[(.*?)\]', read("config/Config.qml"))
        self.assertEqual(len(used), 3)
        self.assertLessEqual(keys(" ".join(used)), registry)

    def test_drawer_modules_match(self):
        drawer = re.findall(r'"(\w+)"', re.search(r"drawerModules: \[(.+?)\]", read("config/Config.qml"))[1])
        self.assertTrue(design.DRAWER(drawer) and design.MODULES(drawer))
        module = read("bar/modules/DrawerModule.qml") + read("tray/ModuleFace.qml")
        for name in drawer:
            self.assertEqual(len(re.findall(rf"\b{name}: ", module)), 2, name)
            self.assertIn(f'module: "{name}"', read(f"bar/modules/{name.capitalize()}.qml"))

    def test_every_settings_page_has_a_view(self):
        views = keys(re.search(r"views: \(\{(.+?)\}\)", read("settings/SettingsView.qml"))[1])
        pages = set(re.findall(r'\bid: "(\w+)"', read("config/SettingsPages.qml")))
        self.assertTrue(pages)
        self.assertEqual(pages, views)


class Install(unittest.TestCase):
    def test_everything_atolon_uses_is_installed(self):
        with tempfile.TemporaryDirectory() as folder:
            done = subprocess.run(["sh", str(ROOT / "install.sh"), "--stage", folder], capture_output=True, text=True)
            self.assertEqual(done.returncode, 0, done.stderr)
            staged = Path(folder)
            imports, paths = set(), set()
            for file in ROOT.rglob("*.qml"):
                text = file.read_text()
                imports.update(re.findall(r"^import qs\.([\w.]+)", text, re.M))
                paths.update(re.findall(r'shellPath\("([^"]+)"\)', text))
            self.assertIn("bar.modules", imports)
            for name in imports:
                self.assertTrue(list((staged / name.replace(".", "/")).glob("*.qml")), f"install.sh no copia {name}")
            for path in paths:
                self.assertTrue((staged / path).exists(), f"install.sh no copia {path}")
            for own in ("tests", "dev", "packaging", ".github"):
                self.assertFalse((staged / own).exists(), f"install.sh copia {own}")


class Themes(unittest.TestCase):
    def test_colors_are_valid(self):
        for file in (ROOT / "themes").glob("*.json"):
            for key, value in json.loads(file.read_text()).items():
                if isinstance(value, str) and value.startswith("#"):
                    self.assertRegex(value, r"^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$", f"{file.name}: {key}")


class MainRule(unittest.TestCase):
    def test_required_checks_exist(self):
        rule = json.loads(read(".github/rulesets/main.json"))
        rules = {r["type"]: r.get("parameters", {}) for r in rule["rules"]}
        self.assertEqual((rule["enforcement"], rule["bypass_actors"]), ("active", []))
        self.assertIn("pull_request", rules)
        required = {c["context"] for c in rules["required_status_checks"]["required_status_checks"]}
        jobs = set(re.findall(r"^  (\w+):$", read(".github/workflows/tests.yml").split("\njobs:\n")[1], re.M))
        self.assertEqual(required, jobs)


if __name__ == "__main__":
    unittest.main()
