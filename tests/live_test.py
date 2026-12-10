"""Runs scripts/live-catalog.sh and scripts/live-wallpaper.sh on temp folders.
Run: python3 tests/live_test.py"""

import json
import os
import subprocess
import tempfile
import time
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOG = os.path.join(ROOT, "scripts", "live-catalog.sh")
LIVE = os.path.join(ROOT, "scripts", "live-wallpaper.sh")


def write(path, text=""):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


class Catalog(unittest.TestCase):
    def test_lists_videos_items_and_players(self):
        with tempfile.TemporaryDirectory() as d:
            videos, ws, bin_ = d + "/Videos", d + "/431960", d + "/bin"
            write(videos + "/sea.webm")
            write(videos + "/sub/rain.MP4")
            write(videos + "/notes.txt")
            write(ws + "/2002/project.json", json.dumps({"title": "Koi", "type": "scene"}))
            write(ws + "/2003/scene.pkg")  # no project.json: skipped
            write(bin_ + "/mpvpaper", "#!/bin/sh\n")
            os.chmod(bin_ + "/mpvpaper", 0o755)
            env = dict(os.environ, PATH=bin_ + ":/usr/bin:/bin")
            out = subprocess.run(["sh", CATALOG, videos, ws], capture_output=True, text=True, env=env, check=True).stdout
            lines = out.splitlines()
            self.assertIn("#have mpvpaper", lines)
            self.assertNotIn("#have linux-wallpaperengine", lines)
            self.assertIn("#video " + videos + "/sea.webm", lines)
            self.assertIn("#video " + videos + "/sub/rain.MP4", lines)
            self.assertFalse(any("notes.txt" in l for l in lines))
            i = lines.index("#we " + ws + "/2002")
            self.assertEqual(json.loads(lines[i + 1])["title"], "Koi")
            self.assertFalse(any("2003" in l for l in lines))

    def test_missing_folders_are_fine(self):
        out = subprocess.run(["sh", CATALOG, "/nonexistent/a", "/nonexistent/b"], capture_output=True, text=True)
        self.assertEqual(out.returncode, 0)
        self.assertFalse(any(l.startswith(("#video", "#we")) for l in out.stdout.splitlines()))


class Player(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.env = dict(os.environ, XDG_RUNTIME_DIR=self.tmp.name)

    def tearDown(self):
        subprocess.run(["sh", LIVE, "stop"], env=self.env)
        self.tmp.cleanup()

    def pid(self):
        with open(self.tmp.name + "/sxmshell-live.pid") as f:
            return int(f.readline().strip())

    def alive(self, pid):
        try:
            os.kill(pid, 0)
        except OSError:
            return False
        # A zombie counts as gone.
        with open("/proc/%d/stat" % pid) as f:
            return f.read().split()[2] != "Z"

    def test_start_replaces_and_stop_ends(self):
        r = subprocess.run(["sh", LIVE, "start", "sleep", "30"], env=self.env)
        self.assertEqual(r.returncode, 0)
        first = self.pid()
        self.assertTrue(self.alive(first))
        subprocess.run(["sh", LIVE, "start", "sleep", "31"], env=self.env, check=True)
        second = self.pid()
        time.sleep(0.2)
        self.assertNotEqual(first, second)
        self.assertFalse(self.alive(first))
        self.assertTrue(self.alive(second))
        subprocess.run(["sh", LIVE, "stop"], env=self.env, check=True)
        time.sleep(0.2)
        self.assertFalse(self.alive(second))
        self.assertFalse(os.path.exists(self.tmp.name + "/sxmshell-live.pid"))

    def test_missing_player_exits_3(self):
        r = subprocess.run(["sh", LIVE, "start", "no-such-player-xyz", "a"], env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 3)
        self.assertIn("no-such-player-xyz", r.stderr)

    def test_stop_never_kills_a_stranger(self):
        # A stale pidfile naming someone else's process is ignored.
        other = subprocess.Popen(["sleep", "30"])
        try:
            write(self.tmp.name + "/sxmshell-live.pid", "%d\nmpvpaper\n" % other.pid)
            subprocess.run(["sh", LIVE, "stop"], env=self.env, check=True)
            time.sleep(0.1)
            self.assertIsNone(other.poll())
        finally:
            other.kill()
            other.wait()


if __name__ == "__main__":
    unittest.main(verbosity=1)
