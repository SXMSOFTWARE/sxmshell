"""scripts/sxm-maint.sh with fake pacman and paccache on PATH (each fake writes
the arguments it got to a log). Run: python3 tests/maint_test.py"""

import os
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HELPER = os.path.join(ROOT, "scripts", "sxm-maint.sh")


class Maint(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.bin = os.path.join(self.tmp.name, "bin")
        os.mkdir(self.bin)
        self.log = os.path.join(self.tmp.name, "log")
        open(self.log, "w").close()
        for t in ("sh",):
            os.symlink(shutil.which(t), os.path.join(self.bin, t))

    def tearDown(self):
        self.tmp.cleanup()

    def tool(self, name, body="exit 0"):
        p = os.path.join(self.bin, name)
        with open(p, "w") as f:
            f.write("#!/bin/sh\necho \"%s $*\" >> %s\n%s\n" % (name, self.log, body))
        os.chmod(p, 0o755)

    def run_helper(self, *args):
        env = {"PATH": "/nonexistent", "SXM_MAINT_PATH": self.bin}
        r = subprocess.run([shutil.which("sh"), HELPER] + list(args), env=env, capture_output=True, text=True, timeout=20)
        with open(self.log) as f:
            return r, f.read().splitlines()

    def test_orphans_are_removed_as_separate_names(self):
        self.tool("pacman", 'case "$1" in -Qdtq) printf "gtk2\\nlib32-libva\\n" ;; esac')
        r, log = self.run_helper("orphans")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(log, ["pacman -Qdtq", "pacman -Rns --noconfirm gtk2 lib32-libva"])

    def test_no_orphans_removes_nothing(self):
        self.tool("pacman", 'case "$1" in -Qdtq) exit 1 ;; esac')
        r, log = self.run_helper("orphans")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(log, ["pacman -Qdtq"])
        self.assertIn("No orphaned packages", r.stdout)

    def test_cache_keeps_three_and_drops_removed(self):
        self.tool("paccache")
        r, log = self.run_helper("cache")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(log, ["paccache -r", "paccache -ruk0"])

    def test_anything_else_is_refused(self):
        self.tool("pacman")
        for args in ([], ["sh"], ["orphans; reboot"], ["--help"]):
            r, log = self.run_helper(*args)
            self.assertEqual(r.returncode, 2, args)
            self.assertEqual(log, [], args)


if __name__ == "__main__":
    unittest.main()
