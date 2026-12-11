"""The version is written in VERSION; the places that repeat it must agree.
Run: python3 tests/version_test.py"""

import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as f:
        return f.read()


class Version(unittest.TestCase):
    def setUp(self):
        self.version = read("VERSION").strip()

    def test_version_is_x_y_z(self):
        self.assertRegex(self.version, r"^\d+\.\d+\.\d+$")

    def test_widgets_service_uses_it(self):
        # Third-party widgets declare the shell versions they work with
        # ("sxmshell": ">=0.1.0"); the catalog compares against this one.
        m = re.search(r'readonly property string version: "([^"]+)"', read("services", "Widgets.qml"))
        self.assertIsNotNone(m)
        self.assertEqual(m.group(1), self.version, "services/Widgets.qml and VERSION differ")

    def test_changelog_has_a_section_for_it(self):
        released = re.findall(r"^## (\d+\.\d+\.\d+)\b", read("CHANGELOG.md"), re.M)
        self.assertTrue(released, "CHANGELOG.md has no released version")
        self.assertEqual(released[0], self.version, "the newest version in CHANGELOG.md is not VERSION")


if __name__ == "__main__":
    unittest.main()
