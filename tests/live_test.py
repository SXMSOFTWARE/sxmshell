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
    def test_localized_videos_folder_and_steam_libraries(self):
        with tempfile.TemporaryDirectory() as home:
            write(home + "/.config/user-dirs.dirs", 'XDG_VIDEOS_DIR="$HOME/Videolar"\n')
            write(home + "/Videolar/10003.mp4")
            write(home + "/Videolar/Recordings/Recording_1.mp4")  # the shell's own recordings
            # Flatpak Steam, with a second library on another disk.
            steam = home + "/.var/app/com.valvesoftware.Steam/.local/share/Steam"
            lib2 = home + "/games/SteamLibrary"
            write(steam + "/steamapps/libraryfolders.vdf",
                  '"libraryfolders"\n{\n\t"0"\n\t{\n\t\t"path"\t\t"%s"\n\t}\n\t"1"\n\t{\n\t\t"path"\t\t"%s"\n\t}\n}\n' % (steam, lib2))
            write(lib2 + "/steamapps/workshop/content/431960/777/project.json", json.dumps({"title": "Sakura"}))
            write(steam + "/steamapps/workshop/content/431960/888/project.json", json.dumps({"title": "Rain"}))
            env = dict(os.environ, HOME=home, XDG_CONFIG_HOME=home + "/.config")
            out = subprocess.run(["sh", CATALOG, home + "/Videos/Wallpapers", home + "/.local/share/Steam/steamapps/workshop/content/431960"],
                                 capture_output=True, text=True, env=env, check=True).stdout
            lines = out.splitlines()
            self.assertIn("#video " + home + "/Videolar/10003.mp4", lines)
            self.assertFalse(any("Recording_1" in l for l in lines))
            self.assertIn("#we " + lib2 + "/steamapps/workshop/content/431960/777", lines)
            self.assertIn("#we " + steam + "/steamapps/workshop/content/431960/888", lines)
            self.assertEqual(len([l for l in lines if l.startswith("#we ")]), 2)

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

    def slot_pid(self, slot):
        with open(self.tmp.name + "/sxmshell-live-%s.pid" % slot) as f:
            return int(f.readline().strip())

    def test_play_runs_one_player_per_slot_and_stop_ends_all(self):
        old = subprocess.run(["sh", LIVE, "start", "sleep", "29"], env=self.env, check=True)
        first = self.pid()
        r = subprocess.run(["sh", LIVE, "play", "DP-1", "sleep", "30", "::", "HDMI-A-1", "sleep", "31"], env=self.env)
        self.assertEqual(r.returncode, 0)
        a, b = self.slot_pid("DP-1"), self.slot_pid("HDMI-A-1")
        time.sleep(0.2)
        self.assertFalse(self.alive(first), "play replaces whatever ran before")
        self.assertTrue(self.alive(a))
        self.assertTrue(self.alive(b))
        # Playing again with fewer slots ends the ones left out.
        subprocess.run(["sh", LIVE, "play", "all", "sleep", "32"], env=self.env, check=True)
        time.sleep(0.2)
        self.assertFalse(self.alive(a))
        self.assertFalse(self.alive(b))
        c = self.slot_pid("all")
        self.assertTrue(self.alive(c))
        subprocess.run(["sh", LIVE, "stop"], env=self.env, check=True)
        time.sleep(0.2)
        self.assertFalse(self.alive(c))
        self.assertEqual([f for f in os.listdir(self.tmp.name) if f.endswith(".pid")], [])

    def test_play_starts_the_others_when_one_player_is_missing(self):
        r = subprocess.run(["sh", LIVE, "play", "DP-1", "no-such-player-xyz", "a", "::", "DP-2", "sleep", "30"],
                           env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 3)
        self.assertIn("no-such-player-xyz", r.stderr)
        self.assertTrue(self.alive(self.slot_pid("DP-2")))

    def test_play_refuses_odd_slot_names(self):
        r = subprocess.run(["sh", LIVE, "play", "../x", "sleep", "30"], env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 2)
        self.assertFalse(os.path.exists(os.path.dirname(self.tmp.name) + "/x.pid"))


THUMBS = os.path.join(ROOT, "scripts", "live-thumbs.sh")


class Thumbs(unittest.TestCase):
    def run_thumbs(self, d, tools, *args):
        bin_ = d + "/bin"
        os.makedirs(bin_, exist_ok=True)
        for name, body in tools.items():
            write(bin_ + "/" + name, "#!/bin/sh\n" + body)
            os.chmod(bin_ + "/" + name, 0o755)
        env = dict(os.environ, PATH=bin_ + ":/usr/bin:/bin")
        # Hide the real tools if this machine has them.
        env["SXM_THUMB_TOOLS"] = " ".join(tools) if tools else "none"
        return subprocess.run(["sh", THUMBS] + list(args), capture_output=True, text=True, env=env)

    def test_makes_missing_thumbnails_with_ffmpegthumbnailer(self):
        with tempfile.TemporaryDirectory() as d:
            write(d + "/sea.webm", "x")
            write(d + "/rain.mp4", "x")
            write(d + "/cache/old.jpg", "done")
            # ffmpegthumbnailer -i SRC -o DEST ...: write the source name into DEST
            tool = 'while [ $# -gt 0 ]; do case $1 in -i) s=$2; shift;; -o) o=$2; shift;; esac; shift; done; echo "$s" > "$o"\n'
            r = self.run_thumbs(d, {"ffmpegthumbnailer": tool},
                                d + "/sea.webm", d + "/cache/new.jpg", d + "/rain.mp4", d + "/cache/old.jpg")
            self.assertEqual(r.returncode, 0, r.stderr)
            # Thumbnails made earlier are reported too, so the shell can use them.
            self.assertEqual(r.stdout.splitlines(), ["#thumb " + d + "/cache/new.jpg", "#thumb " + d + "/cache/old.jpg"])
            with open(d + "/cache/new.jpg") as f:
                self.assertEqual(f.read().strip(), d + "/sea.webm")
            with open(d + "/cache/old.jpg") as f:
                self.assertEqual(f.read(), "done")

    def test_falls_back_to_ffmpeg_and_reports_failures(self):
        with tempfile.TemporaryDirectory() as d:
            write(d + "/sea.webm", "x")
            # ffmpeg ... DEST (last argument)
            tool = 'for a; do last=$a; done; case "$*" in *broken*) exit 1;; esac; echo ok > "$last"\n'
            r = self.run_thumbs(d, {"ffmpeg": tool},
                                d + "/sea.webm", d + "/c/a.jpg", d + "/broken.webm", d + "/c/b.jpg")
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual(r.stdout.splitlines(), ["#thumb " + d + "/c/a.jpg", "#fail " + d + "/broken.webm"])
            self.assertFalse(os.path.exists(d + "/c/b.jpg"), "no half-written thumbnail")

    def test_without_tools_says_so(self):
        with tempfile.TemporaryDirectory() as d:
            r = self.run_thumbs(d, {}, d + "/sea.webm", d + "/c/a.jpg")
            self.assertEqual(r.returncode, 3)
            self.assertEqual(r.stdout.strip(), "#none")


WALLPAPER = os.path.join(ROOT, "scripts", "wallpaper.sh")


class WallpaperOutputs(unittest.TestCase):
    """wallpaper.sh FILE TYPE POS OUTPUTS sets only those screens."""

    def run_with(self, tools, *args):
        d = self.tmp.name
        for name, body in tools.items():
            write(d + "/bin/" + name, "#!/bin/sh\n" + body)
            os.chmod(d + "/bin/" + name, 0o755)
        env = dict(os.environ, PATH=d + "/bin:/usr/bin:/bin", LOG=d + "/log")
        return subprocess.run(["sh", WALLPAPER] + list(args), capture_output=True, text=True, env=env)

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        write(self.tmp.name + "/sea.jpg", "x")

    def tearDown(self):
        self.tmp.cleanup()

    def log(self):
        with open(self.tmp.name + "/log") as f:
            return f.read().splitlines()

    def test_swww_gets_the_outputs(self):
        swww = 'echo "swww $*" >> "$LOG"\n'
        r = self.run_with({"swww": swww}, self.tmp.name + "/sea.jpg", "fade", "0.5,0.5", "DP-1,HDMI-A-1")
        self.assertEqual(r.returncode, 0, r.stderr)
        img = [l for l in self.log() if l.startswith("swww img")]
        self.assertEqual(len(img), 1)
        self.assertIn("-o DP-1,HDMI-A-1", img[0])

    def test_without_outputs_every_screen(self):
        swww = 'echo "swww $*" >> "$LOG"\n'
        self.run_with({"swww": swww}, self.tmp.name + "/sea.jpg")
        img = [l for l in self.log() if l.startswith("swww img")][0]
        self.assertNotIn(" -o ", img)

    def test_hyprpaper_one_line_per_output(self):
        hyprctl = 'echo "hyprctl $*" >> "$LOG"\n'
        pgrep = "exit 0\n"
        r = self.run_with({"hyprctl": hyprctl, "pgrep": pgrep}, self.tmp.name + "/sea.jpg", "fade", "0.5,0.5", "DP-1,HDMI-A-1")
        self.assertEqual(r.returncode, 0, r.stderr)
        f = self.tmp.name + "/sea.jpg"
        lines = self.log()
        self.assertIn("hyprctl hyprpaper wallpaper DP-1," + f, lines)
        self.assertIn("hyprctl hyprpaper wallpaper HDMI-A-1," + f, lines)

    def test_odd_output_names_are_refused(self):
        swww = 'echo "swww $*" >> "$LOG"\n'
        r = self.run_with({"swww": swww}, self.tmp.name + "/sea.jpg", "fade", "0.5,0.5", "DP-1;rm -rf")
        self.assertEqual(r.returncode, 2)


if __name__ == "__main__":
    unittest.main(verbosity=1)
