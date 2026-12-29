import io
import json
import tarfile
import unittest
from unittest import mock

from helpers import Sandbox

import update


def listed(*versions):
    return json.dumps([{"version": v, "es": ["a"], "en": ["b"]} for v in versions])


def archive(files):
    body = io.BytesIO()
    with tarfile.open(fileobj=body, mode="w:gz") as tar:
        for name, text in files.items():
            entry = tarfile.TarInfo(name)
            entry.size = len(text)
            tar.addfile(entry, io.BytesIO(text.encode()))
    return body.getvalue()


class Versions(unittest.TestCase):
    def test_first_three_had_the_day_before_the_month(self):
        self.assertEqual(update.order("2026.28.12.3"), (2026, 12, 28, 3))
        self.assertLess(update.order("2026.28.12.3"), update.order("2026.12.28.4"))
        self.assertLess(update.order("2026.12.28.9"), update.order("2026.12.28.10"))
        self.assertLess(update.order("2026.12.31.1"), update.order("2027.01.01.1"))

    def test_newest_goes_first(self):
        found = update.releases(listed("2026.28.12.3", "2026.12.29.1", "2026.12.28.4"))
        self.assertEqual([r["version"] for r in found], ["2026.12.29.1", "2026.12.28.4", "2026.28.12.3"])

    def test_rejects_a_wrong_list(self):
        for wrong in ("", "{}x", "[1]", '[{"es": []}]', listed("../../x"), listed("2026.12.29")):
            with self.subTest(wrong), self.assertRaises(update.Failure):
                update.releases(wrong)


class Files(Sandbox):
    def setUp(self):
        super().setUp()
        target = self.home / "data/atolon"
        for name, value in {"ROOT": target, "TARGET": target, "PREVIOUS": target.with_name("atolon.previous"), "STATE": self.home / "state/update.json"}.items():
            patch = mock.patch.object(update, name, value)
            patch.start()
            self.addCleanup(patch.stop)

    def put(self, folder, version):
        folder.mkdir(parents=True)
        (folder / "releases.json").write_text(listed(version))

    def test_state_only_offers_newer_versions(self):
        self.put(update.TARGET, "2026.12.28.4")
        self.put(update.PREVIOUS, "2026.28.12.3")
        state = update.save(known=update.releases(listed("2026.12.29.1", "2026.12.28.4", "2026.28.12.3")))
        self.assertEqual([r["version"] for r in state["news"]], ["2026.12.29.1"])
        self.assertEqual((state["kind"], state["current"], state["previous"]), ("installed", "2026.12.28.4", "2026.28.12.3"))
        self.assertEqual(update.read_state(), state)

    def test_swap_goes_back_and_forth(self):
        self.put(update.TARGET, "2026.12.29.1")
        self.put(update.PREVIOUS, "2026.12.28.4")
        update.swap()
        self.assertEqual((update.version(update.TARGET), update.version(update.PREVIOUS)), ("2026.12.28.4", "2026.12.29.1"))

    def test_swap_without_a_previous_version_changes_nothing(self):
        self.put(update.TARGET, "2026.12.29.1")
        with self.assertRaises(OSError):
            update.swap()
        self.assertEqual(update.version(update.TARGET), "2026.12.29.1")

    def test_only_one_task_at_a_time(self):
        held = update.reserve()
        self.assertIsNone(update.reserve())
        held.close()
        again = update.reserve()
        self.assertIsNotNone(again)
        again.close()

    def test_unpack(self):
        source = update.unpack(archive({"Atolon-1/install.sh": "x", "Atolon-1/shell.qml": "y"}), self.home)
        self.assertEqual(source.name, "Atolon-1")

    def test_unpack_rejects_damaged_or_dangerous_files(self):
        for number, body in enumerate((b"nada", archive({"Atolon-1/otra": "x"}), archive({"a/install.sh": "x", "b/x": "x"}), archive({"../fuera": "x"}))):
            folder = self.home / f"case{number}"
            folder.mkdir()
            with self.subTest(number), self.assertRaises(update.Failure):
                update.unpack(body, folder)
        self.assertFalse((self.home / "fuera").exists())


if __name__ == "__main__":
    unittest.main()
