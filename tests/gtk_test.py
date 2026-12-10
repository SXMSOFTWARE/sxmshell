#!/usr/bin/env python3
"""scripts/gtk-theme.sh: GTK apps take the shell's colours and dark mode."""
import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPT = os.path.join(ROOT, "scripts", "gtk-theme.sh")
IMPORT = '@import url("sxmshell-colors.css");'


class Gtk(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.ch = os.path.join(self.tmp.name, "config")
        self.bin = os.path.join(self.tmp.name, "bin")
        self.log = os.path.join(self.tmp.name, "gsettings.log")
        os.makedirs(self.bin)
        self.theme = "'Adwaita'"
        self.write_gsettings()

    def write_gsettings(self):
        p = os.path.join(self.bin, "gsettings")
        with open(p, "w") as f:
            f.write('#!/bin/sh\nif [ "$1" = get ]; then echo "%s"; exit 0; fi\necho "$*" >> "%s"\n' % (self.theme, self.log))
        os.chmod(p, 0o755)

    def tearDown(self):
        self.tmp.cleanup()

    def run_it(self, dark="1"):
        env = dict(os.environ, PATH=self.bin + ":" + os.environ["PATH"])
        p = subprocess.run(["sh", SCRIPT, self.ch, dark, "/* css3 */\n", "/* css4 */\n", "[Settings]\ngtk-application-prefer-dark-theme=1\n"],
                           env=env, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stderr)
        return p

    def read(self, *parts):
        with open(os.path.join(self.ch, *parts)) as f:
            return f.read()

    def gs(self):
        return open(self.log).read() if os.path.exists(self.log) else ""

    def test_writes_colours_and_imports_them(self):
        self.run_it()
        self.assertEqual(self.read("gtk-3.0", "sxmshell-colors.css"), "/* css3 */\n")
        self.assertEqual(self.read("gtk-4.0", "sxmshell-colors.css"), "/* css4 */\n")
        self.assertEqual(self.read("gtk-3.0", "gtk.css"), IMPORT + "\n")
        self.assertEqual(self.read("gtk-4.0", "gtk.css"), IMPORT + "\n")
        self.assertIn("gtk-application-prefer-dark-theme=1", self.read("gtk-3.0", "settings.ini"))
        # libadwaita warns about that key: GTK 4 follows color-scheme instead.
        self.assertFalse(os.path.exists(os.path.join(self.ch, "gtk-4.0", "settings.ini")))

    def test_users_gtk_css_is_kept_below_the_import_once(self):
        os.makedirs(os.path.join(self.ch, "gtk-3.0"))
        with open(os.path.join(self.ch, "gtk-3.0", "gtk.css"), "w") as f:
            f.write("button { padding: 2px; }\n")
        self.run_it()
        self.run_it()
        self.assertEqual(self.read("gtk-3.0", "gtk.css"), IMPORT + "\nbutton { padding: 2px; }\n")

    def test_dark_mode_through_gsettings(self):
        self.run_it("1")
        g = self.gs()
        self.assertIn("set org.gnome.desktop.interface color-scheme prefer-dark", g)
        self.assertIn("set org.gnome.desktop.interface gtk-theme Adwaita-dark", g)
        os.remove(self.log)
        self.run_it("0")
        self.assertIn("color-scheme default", self.gs())
        self.assertIn("gtk-theme Adwaita", self.gs())

    def test_a_custom_gtk_theme_is_left_alone(self):
        self.theme = "'Catppuccin-Mocha'"
        self.write_gsettings()
        self.run_it()
        self.assertIn("color-scheme prefer-dark", self.gs())
        self.assertNotIn("gtk-theme", self.gs())


if __name__ == "__main__":
    unittest.main()
