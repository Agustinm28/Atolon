import datetime
import json
import unittest

from helpers import ROOT

import release

CHANGES = """#### [Unreleased] ####

# What’s Changed

A **short** summary.

# Changelog

### Fixes

- Fixed something.

### New

##### Improvements

- Improved something:
  - With a detail.

#### [2026.12.28.4] ####

# What’s Changed

Older.

# Changelog

### New

- First.
"""
RELEASES = [{"version": "2026.12.28.4", "es": ["Primera"], "en": ["First"]}]


class Numbers(unittest.TestCase):
    def test_restart_every_day(self):
        self.assertEqual(release.following(RELEASES, datetime.date(2026, 12, 28)), "2026.12.28.5")
        self.assertEqual(release.following(RELEASES, datetime.date(2027, 1, 3)), "2027.01.03.1")

    def test_check_rejects_a_wrong_list(self):
        newer = {"version": "2026.12.29.1", "es": ["a"], "en": ["b"]}
        self.assertEqual(release.check([newer, *RELEASES]), newer)
        for wrong in ([], [*RELEASES, newer], RELEASES * 2, [{**newer, "es": []}], [{**newer, "en": ["b", "c"]}], [{**newer, "version": "1.0"}]):
            with self.subTest(wrong), self.assertRaises(ValueError):
                release.check(wrong)


class Changelog(unittest.TestCase):
    def test_release_takes_what_was_pending(self):
        log = release.rename(CHANGES, "2026.12.29.1")
        found = release.check_log(log, [{"version": "2026.12.29.1"}, *RELEASES])
        self.assertEqual(list(found), ["Unreleased", "2026.12.29.1", "2026.12.28.4"])
        self.assertIn("  - With a detail.", found["2026.12.29.1"])
        self.assertNotIn("### New", found["2026.12.29.1"], "las secciones vacías no se publican")
        self.assertEqual(found["2026.12.28.4"], release.blocks(CHANGES)["2026.12.28.4"])

    def test_nothing_pending_cannot_be_released(self):
        empty = release.rename(CHANGES, "2026.12.29.1")
        with self.assertRaises(ValueError):
            release.rename(empty, "2026.12.29.2")
        with self.assertRaises(ValueError):
            release.rename(CHANGES.replace("A **short** summary.", ""), "2026.12.29.1")

    def test_check_rejects_a_wrong_file(self):
        release.check_log(CHANGES, RELEASES)
        for old, new in (("# Changelog\n\n### Fixes", "### Fixes"), ("### Fixes", "### Bugs"), ("#### [Unreleased] ####", "#### [Next] ####"),
                         ("- First.", ""), ("[2026.12.28.4]", "[2026.12.28.3]"), ("#### [Unreleased]", "Hello\n\n#### [Unreleased]")):
            with self.subTest(new), self.assertRaises(ValueError):
                release.check_log(CHANGES.replace(old, new, 1), RELEASES)

    def test_notes_are_only_the_newest_version(self):
        log = release.rename(CHANGES, "2026.12.29.1")
        notes = release.notes_for([{"version": "2026.12.29.1"}, *RELEASES], log)
        self.assertTrue(notes.startswith("# What’s Changed\n\nA **short** summary."))
        self.assertNotIn("Older.", notes)
        self.assertTrue(notes.endswith("/compare/2026.12.28.4...2026.12.29.1"))

    def test_project_files_agree(self):
        releases = json.loads((ROOT / "releases.json").read_text())
        release.check(releases)
        release.check_log((ROOT / "CHANGELOG.md").read_text(), releases)


if __name__ == "__main__":
    unittest.main()
