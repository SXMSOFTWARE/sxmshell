"""Tests for scripts/sxm-cat.py, the terminal cat. Run: python3 tests/cat_test.py"""

import importlib.util
import json
import os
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


if __name__ == "__main__":
    unittest.main(verbosity=1)
