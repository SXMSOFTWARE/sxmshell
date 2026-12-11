"""packaging/aur/sxmshell-git/PKGBUILD: valid bash, and its packages in
step with scripts/install.sh. Run: python3 tests/packaging_test.py"""

import os
import re
import subprocess
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PKGBUILD = os.path.join(ROOT, "packaging", "aur", "sxmshell-git", "PKGBUILD")
INSTALL = os.path.join(ROOT, "scripts", "install.sh")


def bash_array(path, name):
    out = subprocess.run(["bash", "-c", 'source "$1" >/dev/null 2>&1; printf "%s\\n" "${' + name + '[@]}"', "sh", path],
                         capture_output=True, text=True, check=True).stdout
    return [line for line in out.splitlines() if line]


def install_array(name):
    # The arrays only: sourcing the installer would run it.
    with open(INSTALL) as f:
        text = f.read()
    m = re.search(r"^" + name + r"=\((.*?)\)", text, re.S | re.M)
    words = []
    for line in m.group(1).splitlines():
        words += line.split("#", 1)[0].split()
    return words


class Packaging(unittest.TestCase):
    def test_bash_syntax(self):
        subprocess.run(["bash", "-n", PKGBUILD], check=True)

    def test_metadata(self):
        self.assertEqual(bash_array(PKGBUILD, "license"), ["GPL-3.0-only"])
        self.assertEqual(bash_array(PKGBUILD, "arch"), ["any"])
        self.assertEqual(bash_array(PKGBUILD, "provides"), ["sxmshell"])

    def test_dependencies_follow_the_installer(self):
        depends = set(bash_array(PKGBUILD, "depends"))
        optional = {o.split(":", 1)[0] for o in bash_array(PKGBUILD, "optdepends")}
        for p in install_array("PACMAN_PKGS") + install_array("MAYBE_AUR"):
            self.assertIn(p, depends, p)
        for p in install_array("OPTIONAL_PKGS"):
            self.assertIn(p, optional, p)
        for p in install_array("AUR_PKGS"):
            self.assertTrue(p in depends or p in optional, p)

    def test_commands(self):
        with open(PKGBUILD) as f:
            text = f.read()
        for cmd in ("sxmshell", "sxmshell-doctor", "sxm-cat", "sxm-sound-check", "sxm-cellar", "sxmshell-setup"):
            self.assertIn('"$pkgdir/usr/bin/' + cmd + '"', text, cmd)
        for script in ("start.sh", "sxmshell-doctor.sh", "sxm-cat.py", "sxm-sound-check.py", "sxm-cellar.py", "install.sh"):
            self.assertTrue(os.access(os.path.join(ROOT, "scripts", script), os.X_OK), script)


if __name__ == "__main__":
    unittest.main()
