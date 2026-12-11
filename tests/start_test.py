"""scripts/start.sh: the environment it starts the shell with.
Run: python3 tests/start_test.py"""

import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
START = os.path.join(ROOT, "scripts", "start.sh")


class Start(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = self.tmp.name
        self.icons = os.path.join(self.home, "icons")
        os.makedirs(self.icons)

    def tearDown(self):
        self.tmp.cleanup()

    def theme(self, name):
        os.makedirs(os.path.join(self.icons, name))
        with open(os.path.join(self.icons, name, "index.theme"), "w") as f:
            f.write("[Icon Theme]\nName=%s\n" % name)

    def env(self, **extra):
        env = {"HOME": self.home, "PATH": os.environ["PATH"], "SXM_START_PRINT": "1",
               "SXM_ICON_DIRS": self.icons, "SXM_GSETTINGS_ICON": ""}
        env.update(extra)
        p = subprocess.run(["bash", START], env=env, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stderr)
        return dict(line.split("=", 1) for line in p.stdout.splitlines() if "=" in line)

    def test_flatpak_exports_are_searched(self):
        dirs = self.env(XDG_DATA_DIRS="/usr/share")["XDG_DATA_DIRS"].split(":")
        self.assertIn(self.home + "/.local/share/flatpak/exports/share", dirs)
        self.assertIn("/var/lib/flatpak/exports/share", dirs)
        self.assertIn("/usr/share", dirs)

    def test_defaults_when_data_dirs_unset(self):
        dirs = self.env()["XDG_DATA_DIRS"].split(":")
        self.assertIn("/usr/share", dirs)
        self.assertIn("/usr/local/share", dirs)

    def test_flatpak_dirs_not_added_twice(self):
        given = "/var/lib/flatpak/exports/share:/usr/share"
        dirs = self.env(XDG_DATA_DIRS=given)["XDG_DATA_DIRS"].split(":")
        self.assertEqual(dirs.count("/var/lib/flatpak/exports/share"), 1)

    def test_uses_the_desktop_icon_theme(self):
        self.theme("Papirus-Dark")
        self.theme("Tela")
        self.assertEqual(self.env(SXM_GSETTINGS_ICON="Tela")["QS_ICON_THEME"], "Tela")

    def test_adwaita_falls_back_to_papirus(self):
        # Adwaita has almost no application icons.
        self.theme("Papirus-Dark")
        self.theme("Adwaita")
        self.assertEqual(self.env(SXM_GSETTINGS_ICON="Adwaita")["QS_ICON_THEME"], "Papirus-Dark")

    def test_missing_theme_falls_back(self):
        self.theme("Papirus-Dark")
        self.assertEqual(self.env(SXM_GSETTINGS_ICON="Gone")["QS_ICON_THEME"], "Papirus-Dark")

    def test_explicit_theme_wins(self):
        self.theme("Papirus-Dark")
        self.assertEqual(self.env(QS_ICON_THEME="Mine")["QS_ICON_THEME"], "Mine")

    def test_hicolor_when_nothing_installed(self):
        self.assertEqual(self.env()["QS_ICON_THEME"], "hicolor")


    def monitors(self):
        return os.path.join(self.home, ".config", "hypr", "sxmshell-monitors.lua")

    def test_screens_on_trial_go_back(self):
        # The shell stopped while a screen change was still on trial.
        os.makedirs(os.path.dirname(self.monitors()))
        with open(self.monitors(), "w") as f:
            f.write("trial")
        with open(self.monitors() + ".revert", "w") as f:
            f.write("before")
        self.env()
        with open(self.monitors()) as f:
            self.assertEqual(f.read(), "before")
        self.assertFalse(os.path.exists(self.monitors() + ".revert"))

    def test_screens_on_trial_without_a_file_before(self):
        os.makedirs(os.path.dirname(self.monitors()))
        with open(self.monitors(), "w") as f:
            f.write("trial")
        open(self.monitors() + ".revert", "w").close()
        self.env()
        self.assertFalse(os.path.exists(self.monitors()))
        self.assertFalse(os.path.exists(self.monitors() + ".revert"))

    def test_kept_screens_stay(self):
        os.makedirs(os.path.dirname(self.monitors()))
        with open(self.monitors(), "w") as f:
            f.write("kept")
        self.env()
        with open(self.monitors()) as f:
            self.assertEqual(f.read(), "kept")

if __name__ == "__main__":
    unittest.main()
