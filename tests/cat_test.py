"""Tests for scripts/sxm-cat.py, the terminal cat. Run: python3 tests/cat_test.py"""

import importlib.util
import json
import os
import shutil
import subprocess
import re
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spec = importlib.util.spec_from_file_location("sxmcat", os.path.join(ROOT, "scripts", "sxm-cat.py"))
cat = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cat)

ANSI = re.compile(r"\x1b\[[0-9;]*m")


def plain(lines):
    return [ANSI.sub("", l) for l in lines]


class Paths(unittest.TestCase):
    def test_reads_the_mascot_paths(self):
        parts = cat.load_parts()
        for name in ["head", "earL", "earR", "eyeL", "eyeR", "nose", "dripMain"]:
            self.assertIn(name, parts)
        self.assertEqual(cat.PIVOTS["earL"], (35.0, 38.0))
        self.assertEqual(cat.PUPILS["eyeL"], (23.0, 55.0, 2.6, 8.0))

    def test_flatten_closes_a_polygon(self):
        polys = cat.flatten("M 0 0 L 10 0 C 10 5, 10 5, 10 10 Z", steps=4)
        self.assertEqual(len(polys), 1)
        self.assertEqual(polys[0][0], (0.0, 0.0))
        self.assertEqual(polys[0][-1], (10.0, 10.0))
        self.assertEqual(len(polys[0]), 2 + 4)

    def test_inside(self):
        sq = [(0, 0), (10, 0), (10, 10), (0, 10)]
        self.assertTrue(cat.inside(sq, 5, 5))
        self.assertFalse(cat.inside(sq, 15, 5))

    def test_rotate_about_pivot(self):
        (x, y), = cat.rotate([(10.0, 0.0)], (0.0, 0.0), 90)
        self.assertAlmostEqual(x, 0.0, places=6)
        self.assertAlmostEqual(y, 10.0, places=6)


class Face(unittest.TestCase):
    def test_eyes_are_holes_with_pupils(self):
        g = cat.raster(cat.Pose(), 100, 120)
        self.assertEqual(g[20][50], cat.EMPTY)   # above the head, between the ears
        self.assertEqual(g[50][10], cat.BODY)    # cheek, left of the left eye
        self.assertEqual(g[48][32], cat.EYE)     # inside the left eye, off the pupil
        self.assertEqual(g[55][23], cat.PUPIL)

    def test_blink_closes_the_eyes(self):
        open_ = cat.raster(cat.Pose(), 100, 120)
        shut = cat.raster(cat.Pose(blink=1.0), 100, 120)
        count = lambda g, v: sum(row.count(v) for row in g)
        self.assertGreater(count(open_, cat.EYE), 200)
        self.assertLess(count(shut, cat.EYE), count(open_, cat.EYE) // 4)

    def test_ear_twitch_moves_the_ear(self):
        still = cat.raster(cat.Pose(), 100, 120)
        twitch = cat.raster(cat.Pose(earL=-18), 100, 120)
        self.assertNotEqual([row[:45] for row in still[:30]], [row[:45] for row in twitch[:30]])

    def test_look_moves_the_pupils(self):
        g = cat.raster(cat.Pose(look=1.0), 100, 120)
        self.assertNotEqual(g[55][23], cat.PUPIL)
        self.assertEqual(g[55][27], cat.PUPIL)


class Render(unittest.TestCase):
    def test_half_blocks_fit_the_size(self):
        lines = cat.render(cat.Pose(), 30, 18, cat.DEFAULT_PALETTE, color=False)
        self.assertEqual(len(lines), 18)
        self.assertTrue(all(len(l) == 30 for l in plain(lines)))
        self.assertTrue(set("".join(plain(lines))) <= set(" ▀▄█"))

    def test_colors_come_from_the_palette(self):
        pal = dict(cat.DEFAULT_PALETTE, fg="#102030")
        out = "".join(cat.render(cat.Pose(), 30, 18, pal, color=True))
        self.assertIn("38;2;16;32;48", out)

    def test_spin_front_and_side(self):
        front = plain(cat.spin_frame(0, 40, 22, cat.DEFAULT_PALETTE, color=False))
        side = plain(cat.spin_frame(90, 40, 22, cat.DEFAULT_PALETTE, color=False))
        width = lambda ls: max((len(l.rstrip()) - (len(l) - len(l.lstrip()))) for l in ls if l.strip())
        self.assertGreater(width(front), 25)
        self.assertLess(width(side), 12)
        self.assertTrue(set("".join(front)) <= set(cat.RAMP + " "))

    def test_spin_shades_turn_with_the_light(self):
        a = "".join(plain(cat.spin_frame(20, 40, 22, cat.DEFAULT_PALETTE, color=False)))
        b = "".join(plain(cat.spin_frame(160, 40, 22, cat.DEFAULT_PALETTE, color=False)))
        self.assertNotEqual(a, b)


class Palette(unittest.TestCase):
    def test_defaults_without_a_file(self):
        self.assertEqual(cat.load_palette("/nonexistent/palette.json"), cat.DEFAULT_PALETTE)

    def test_reads_the_shell_palette(self):
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
            json.dump({"fg": "#eeeeee", "accent": "#ff0055", "junk": 1}, f)
        try:
            p = cat.load_palette(f.name)
        finally:
            os.unlink(f.name)
        self.assertEqual(p["fg"], "#eeeeee")
        self.assertEqual(p["accent"], "#ff0055")
        self.assertEqual(p["dim"], cat.DEFAULT_PALETTE["dim"])
        self.assertNotIn("junk", p)

    def test_bad_colors_are_ignored(self):
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
            json.dump({"fg": "red; rm -rf"}, f)
        try:
            self.assertEqual(cat.load_palette(f.name)["fg"], cat.DEFAULT_PALETTE["fg"])
        finally:
            os.unlink(f.name)


class Timeline(unittest.TestCase):
    def test_idle_pose_blinks_and_twitches(self):
        poses = [cat.idle_pose(t / 30.0) for t in range(30 * 12)]
        self.assertTrue(any(p.blink > 0.9 for p in poses))
        self.assertTrue(any(abs(p.earL) > 5 or abs(p.earR) > 5 for p in poses))
        self.assertTrue(any(abs(p.look) > 0.5 for p in poses))
        self.assertGreater(sum(1 for p in poses if p.blink == 0 and p.earL == 0 and p.earR == 0) / len(poses), 0.5)


class Moods(unittest.TestCase):
    def test_reaction_to_a_command(self):
        self.assertEqual(cat.reaction(1, 2), ("sad", "exit 1"))
        self.assertEqual(cat.reaction(127, 0.1), ("sad", "exit 127"))
        self.assertIsNone(cat.reaction(130, 40), "Ctrl+C is not a failure")
        self.assertIsNone(cat.reaction(0, 5))
        self.assertEqual(cat.reaction(0, 45), ("happy", "done in 45s"))
        self.assertEqual(cat.reaction(0, 75), ("happy", "done in 1m 15s"))
        self.assertEqual(cat.reaction(0, 3725), ("happy", "done in 1h 2m"))
        self.assertIsNone(cat.reaction(0, 45, long=60))

    def test_sad_droops_and_happy_perks(self):
        sad = [cat.mood_pose("sad", t / 10.0) for t in range(20)]
        late = sad[-1]
        self.assertLessEqual(late.earL, -20)
        self.assertGreaterEqual(late.earR, 20)
        self.assertTrue(all(0.3 <= p.blink <= 0.6 for p in sad[5:]), [p.blink for p in sad])
        happy = [cat.mood_pose("happy", t / 10.0) for t in range(20)]
        self.assertTrue(any(p.blink >= 0.85 for p in happy), "a happy squint")
        self.assertTrue(any(abs(p.earL) > 5 for p in happy), "ears wiggle")

    def test_react_prints_the_cat_and_the_caption(self):
        import io
        import contextlib
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            cat.main(["--react", "1", "3", "--size", "20x6", "--no-color", "--once"])
        lines = buf.getvalue().splitlines()
        self.assertEqual(len(lines), 7)
        self.assertIn("exit 1", lines[-1])
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            cat.main(["--react", "0", "1", "--once"])
        self.assertEqual(buf.getvalue(), "")

    def fake_root(self):
        import tempfile
        d = tempfile.mkdtemp()
        def put(path, text):
            full = os.path.join(d, path)
            os.makedirs(os.path.dirname(full), exist_ok=True)
            with open(full, "w") as f:
                f.write(text)
        put("etc/os-release", 'NAME="Arch Linux"\nPRETTY_NAME="Arch Linux"\nID=arch\n')
        put("proc/uptime", "7530.12 20000.0\n")
        put("proc/meminfo", "MemTotal:       16303032 kB\nMemFree:         1000000 kB\nMemAvailable:   12000000 kB\n")
        put("proc/cpuinfo", "processor\t: 0\nmodel name\t: AMD Ryzen 7 5800X 8-Core Processor\nprocessor\t: 1\nmodel name\t: AMD Ryzen 7 5800X 8-Core Processor\n")
        put("proc/sys/kernel/osrelease", "6.12.1-arch1-1\n")
        for pkg in ("bash-5.2-1", "fish-3.7-1", "kitty-0.36-1"):
            os.makedirs(os.path.join(d, "var/lib/pacman/local", pkg))
        put("sys/class/dmi/id/product_name", "B550 AORUS ELITE\n")
        put("sys/class/dmi/id/sys_vendor", "Gigabyte Technology Co., Ltd.\n")
        os.makedirs(os.path.join(d, "var/lib/flatpak/app/app.zen_browser.zen"))
        put("home/deniz/.config/gtk-3.0/settings.ini", "[Settings]\ngtk-theme-name=Adwaita-dark\ngtk-icon-theme-name=Papirus-Dark\n")
        put("home/deniz/.config/kitty/kitty.conf", "font_family JetBrains Mono\nfont_size 11.0\n")
        return d

    def test_sysinfo_fills_the_rest(self):
        env = {"HOME": "/home/deniz", "LANG": "tr_TR.UTF-8", "KITTY_WINDOW_ID": "1"}
        root = self.fake_root()
        with open(os.path.join(root, "proc/meminfo"), "a") as f:
            f.write("SwapTotal:       8388604 kB\nSwapFree:        8388604 kB\n")
        lspci = '01:00.0 "VGA compatible controller" "Advanced Micro Devices, Inc. [AMD/ATI]" "Navi 22 [Radeon RX 6700/6700 XT/6750 XT / 6800M/6850M XT]" -rc1 "XFX Limited" "Device 6701"\n'
        info = dict(cat.sysinfo(root, env, shell="fish", run=lambda cmd: lspci if cmd[0] == "lspci" else ""))
        self.assertEqual(info["GPU"], "AMD Radeon RX 6700/6700 XT/6750 XT")
        self.assertEqual(info["Host"], "B550 AORUS ELITE")
        self.assertEqual(info["Swap"], "0.0 GiB / 8.0 GiB")
        self.assertEqual(info["Packages"], "3 (pacman), 1 (flatpak)")
        self.assertEqual(info["Theme"], "Adwaita-dark")
        self.assertEqual(info["Icons"], "Papirus-Dark")
        self.assertEqual(info["Font"], "JetBrains Mono 11")
        self.assertEqual(info["Locale"], "tr_TR.UTF-8")
        self.assertIn("Disk (/)", info)
        # Not on screen for anyone looking over a shoulder or at a screenshot.
        self.assertNotIn("Local IP", info)

    def test_gpu_names(self):
        nv = '01:00.0 "VGA compatible controller" "NVIDIA Corporation" "AD104 [GeForce RTX 4070]" -ra1 "ASUSTeK" "Device"\n'
        self.assertEqual(cat._gpu(nv), "NVIDIA GeForce RTX 4070")
        intel = '00:02.0 "VGA compatible controller" "Intel Corporation" "Alder Lake-P GT2 [Iris Xe Graphics]" -r0c "Lenovo" "Device"\n'
        self.assertEqual(cat._gpu(intel), "Intel Iris Xe Graphics")
        two = nv + '00:02.0 "Display controller" "Advanced Micro Devices, Inc. [AMD/ATI]" "Raphael" -rc1 "x" "y"\n'
        self.assertEqual(cat._gpu(two), "NVIDIA GeForce RTX 4070, AMD Raphael")
        self.assertEqual(cat._gpu('00:1f.3 "Audio device" "Intel Corporation" "HDA"\n'), "")
        self.assertEqual(cat._gpu(""), "")

    def test_live_frame_redraws_only_the_cat(self):
        seq = cat.live_frame(["ab", "c"], top=5, cat_w=4)
        self.assertTrue(seq.startswith("\x1b7"))
        self.assertTrue(seq.endswith("\x1b8"))
        self.assertIn("\x1b[5;1Hab  ", seq)
        self.assertIn("\x1b[6;1Hc   ", seq)
        # Erasing to the end of the line would wipe the info beside the cat.
        self.assertNotIn("\x1b[K", seq)

    def test_fish_hook_stops_the_live_greeting(self):
        f = cat.hook("fish")
        self.assertIn("fish_preexec", f)
        self.assertIn("sxm-cat-greet.$fish_pid", f)

    def test_sysinfo_reads_the_system(self):
        env = {"HYPRLAND_INSTANCE_SIGNATURE": "x", "KITTY_WINDOW_ID": "1", "TERM": "xterm-kitty"}
        info = dict(cat.sysinfo(self.fake_root(), env, shell="fish"))
        self.assertEqual(info["OS"], "Arch Linux")
        self.assertEqual(info["Kernel"], "6.12.1-arch1-1")
        self.assertEqual(info["Uptime"], "2h 5m")
        self.assertEqual(info["WM"], "Hyprland")
        self.assertEqual(info["Shell"], "fish")
        self.assertEqual(info["Terminal"], "kitty")
        self.assertEqual(info["CPU"], "AMD Ryzen 7 5800X (2)")
        self.assertEqual(info["Memory"], "4.1 GiB / 15.5 GiB")
        self.assertEqual(info["Packages"], "3 (pacman), 1 (flatpak)")

    def test_sysinfo_leaves_out_what_it_cannot_read(self):
        import tempfile
        info = dict(cat.sysinfo(tempfile.mkdtemp(), {}, shell=""))
        self.assertNotIn("OS", info)
        self.assertNotIn("Packages", info)
        self.assertNotIn("Shell", info)

    def greet(self, cols, rows=30):
        import io
        import contextlib
        buf = io.StringIO()
        old = shutil.get_terminal_size
        shutil.get_terminal_size = lambda fallback=(80, 24): os.terminal_size((cols, rows))
        try:
            with contextlib.redirect_stdout(buf):
                self.assertEqual(cat.main(["--greet", "--no-color"]), 0)
        finally:
            shutil.get_terminal_size = old
        return buf.getvalue().splitlines()

    def test_greet_shows_the_3d_cat_with_system_info_beside_it(self):
        lines = self.greet(100)
        self.assertTrue(8 <= len(lines) <= 16, len(lines))
        self.assertTrue(all(len(l) < 100 for l in lines), max(len(l) for l in lines))
        text = "\n".join(lines)
        self.assertIn("@", text)
        self.assertTrue(any("OS" in l and l.index("OS") > 20 for l in lines), text)
        # The shaded 3D logo, not the flat half-block picture.
        self.assertTrue(any(c in text for c in "%#*@"))
        self.assertNotIn("\u2580", text)

    def test_greet_stacks_info_under_the_cat_when_narrow(self):
        lines = self.greet(44)
        self.assertTrue(all(len(l) < 44 for l in lines), max(len(l) for l in lines))
        i = next(i for i, l in enumerate(lines) if "Kernel" in l)
        self.assertGreater(i, 6)

    def test_greet_can_be_turned_off(self):
        import io
        import contextlib
        buf = io.StringIO()
        old = os.environ.get("SXM_CAT_GREET")
        os.environ["SXM_CAT_GREET"] = "0"
        try:
            with contextlib.redirect_stdout(buf):
                cat.main(["--greet"])
        finally:
            if old is None:
                del os.environ["SXM_CAT_GREET"]
            else:
                os.environ["SXM_CAT_GREET"] = old
        self.assertEqual(buf.getvalue(), "")

    def test_shell_hooks(self):
        self.assertIn("PROMPT_COMMAND", cat.hook("bash"))
        self.assertIn("sxm-cat --react", cat.hook("bash"))
        z = cat.hook("zsh")
        self.assertIn("add-zsh-hook precmd", z)
        self.assertIn("add-zsh-hook preexec", z)
        self.assertIn("fish_postexec", cat.hook("fish"))
        self.assertIn("CMD_DURATION", cat.hook("fish"))
        with self.assertRaises(ValueError):
            cat.hook("tcsh")

    @unittest.skipIf(shutil.which("fish") is None, "no fish")
    def test_fish_hook_takes_pasted_lines(self):
        # Several pasted lines run as one command: the hook gets them in one
        # argument with newlines, and must not trip over them.
        with tempfile.TemporaryDirectory() as d:
            calls = os.path.join(d, "calls")
            stub = os.path.join(d, "sxm-cat")
            with open(stub, "w") as f:
                f.write("#!/bin/sh\necho \"$@\" >> " + calls + "\n")
            os.chmod(stub, 0o755)
            script = cat.hook("fish") + "\nset CMD_DURATION 1200\n" + \
                "__sxm_cat_react 'chmod +x a.sh\n./a.sh   # yorum\n./a.sh --liste'\n" + \
                "__sxm_cat_react '   '\n__sxm_cat_react 'ls'\n"
            p = subprocess.run(["fish", "--no-config", "-c", script], capture_output=True, text=True,
                               env=dict(os.environ, PATH=d + ":" + os.environ["PATH"], XDG_RUNTIME_DIR=d))
            self.assertEqual(p.stderr, "")
            with open(calls) as f:
                self.assertEqual(len(f.read().splitlines()), 2)

    def test_bash_hook_runs(self):
        import subprocess
        with tempfile.TemporaryDirectory() as d:
            # A stand-in sxm-cat that records how it was called.
            with open(d + "/sxm-cat", "w") as f:
                f.write('#!/bin/sh\necho "$*" >> "%s/calls"\n' % d)
            os.chmod(d + "/sxm-cat", 0o755)
            # Like an interactive shell: PS0 is expanded before a command,
            # PROMPT_COMMAND after it; an empty line expands only the latter.
            step = ': "${PS0@P}"\n%s\neval "$PROMPT_COMMAND"\n'
            script = cat.hook("bash") + "\n" + step % "false" + 'eval "$PROMPT_COMMAND"\n' + step % "true"
            env = dict(os.environ, PATH=d + ":/usr/bin:/bin")
            subprocess.run(["bash", "-c", script], env=env, check=False)
            with open(d + "/calls") as f:
                calls = f.read().splitlines()
            self.assertEqual(calls[0].split()[:2], ["--react", "1"])
            self.assertEqual(calls[1].split()[:2], ["--react", "0"])
            self.assertEqual(len(calls), 2, "an empty line does not react again")


if __name__ == "__main__":
    unittest.main(verbosity=1)
