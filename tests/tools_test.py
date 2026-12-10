"""scripts/record.sh and scripts/ocr.sh with fake tools on PATH (each fake
writes the arguments it got to a log). Run: python3 tests/tools_test.py"""

import os
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPTS = os.path.join(ROOT, "scripts")


class Fakes:
    def __init__(self):
        self.dir = tempfile.mkdtemp()
        self.bin = os.path.join(self.dir, "bin")
        os.mkdir(self.bin)
        self.log = os.path.join(self.dir, "log")
        open(self.log, "w").close()
        # Basic tools the scripts use, from the real system.
        for t in ("sh", "dirname", "mkdir", "grep", "tr", "printf", "cat", "tail", "head"):
            p = shutil.which(t)
            if p:
                os.symlink(p, os.path.join(self.bin, t))

    def tool(self, name, body="exit 0"):
        p = os.path.join(self.bin, name)
        with open(p, "w") as f:
            f.write("#!/bin/sh\necho \"%s $*\" >> %s\n%s\n" % (name, self.log, body))
        os.chmod(p, 0o755)

    def run(self, script, *args):
        env = {"PATH": self.bin, "HOME": self.dir}
        r = subprocess.run([os.path.join(SCRIPTS, script)] + list(args), env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=20)
        with open(self.log) as f:
            return r, f.read()

    def close(self):
        shutil.rmtree(self.dir)


class Record(unittest.TestCase):
    def setUp(self):
        self.f = Fakes()
        self.out = os.path.join(self.f.dir, "Videos", "R", "a.mp4")

    def tearDown(self):
        self.f.close()

    def test_region_with_audio(self):
        self.f.tool("slurp", "echo '10,20 300x200'")
        self.f.tool("wf-recorder")
        r, log = self.f.run("record.sh", "region", "DP-1", "alsa_output.x.monitor", self.out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("wf-recorder -f %s -g 10,20 300x200 --audio=alsa_output.x.monitor" % self.out, log)
        self.assertTrue(os.path.isdir(os.path.dirname(self.out)))

    def test_screen_without_audio(self):
        self.f.tool("wf-recorder")
        r, log = self.f.run("record.sh", "screen", "DP-1", "", self.out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("wf-recorder -f %s -o DP-1\n" % self.out, log)
        self.assertNotIn("slurp", log)

    def test_cancelled_region(self):
        self.f.tool("slurp", "exit 1")
        self.f.tool("wf-recorder")
        r, log = self.f.run("record.sh", "region", "", "", self.out)
        self.assertEqual(r.returncode, 2)
        self.assertNotIn("wf-recorder", log)

    def test_missing_recorder(self):
        r, _ = self.f.run("record.sh", "screen", "", "", self.out)
        self.assertEqual(r.returncode, 3)
        self.assertIn("wf-recorder", r.stderr)


class Ocr(unittest.TestCase):
    def setUp(self):
        self.f = Fakes()
        self.f.tool("grim", "echo PNG")
        self.f.tool("wl-copy", "cat >/dev/null")
        self.f.tool("slurp", "echo '0,0 10x10'")

    def tearDown(self):
        self.f.close()

    def tess(self, langs, text):
        self.f.tool("tesseract", 'if [ "$1" = --list-langs ]; then printf "List of available languages (%d):\\n' + langs.replace("\n", "\\n") + '\\n"; exit 0; fi\ncat >/dev/null; printf "' + text + '"')

    def test_turkish_and_english_when_both_installed(self):
        self.tess("eng\nosd\ntur", "Merhaba d\\303\\274nya\\n")
        r, log = self.f.run("ocr.sh")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("tesseract - - -l tur+eng", log)
        self.assertIn("wl-copy", log)
        self.assertIn("Merhaba", r.stdout)

    def test_english_only(self):
        self.tess("eng\nosd", "Hello")
        r, log = self.f.run("ocr.sh")
        self.assertIn("-l eng", log)

    def test_no_text_found(self):
        self.tess("eng", "  \\n")
        r, log = self.f.run("ocr.sh")
        self.assertEqual(r.returncode, 5)
        self.assertNotIn("wl-copy", log)

    def test_cancelled(self):
        self.tess("eng", "x")
        self.f.tool("slurp", "exit 1")
        r, log = self.f.run("ocr.sh")
        self.assertEqual(r.returncode, 2)
        self.assertNotIn("grim", log)

    def test_missing_tesseract(self):
        r, _ = self.f.run("ocr.sh")
        self.assertEqual(r.returncode, 3)
        self.assertIn("tesseract", r.stderr)


if __name__ == "__main__":
    unittest.main()
