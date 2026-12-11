"""scripts/sxm-top.py: parsing /proc, ranking, and the safe kill.
Run: python3 tests/top_test.py"""

import importlib.util
import os
import signal
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spec = importlib.util.spec_from_file_location("sxmtop", os.path.join(ROOT, "scripts", "sxm-top.py"))
top = importlib.util.module_from_spec(spec)
spec.loader.exec_module(top)


def stat_line(pid, comm, ppid, utime, stime, start):
    # Fields 3..22: state ppid pgrp session tty tpgid flags minflt cminflt
    # majflt cmajflt utime stime cutime cstime prio nice threads itreal start
    rest = ["S", ppid, 1, 1, 0, -1, 0, 0, 0, 0, 0, utime, stime, 0, 0, 20, 0, 1, 0, start, 0, 0]
    return "%d (%s) %s\n" % (pid, comm, " ".join(str(x) for x in rest))


class Parse(unittest.TestCase):
    def test_comm_with_spaces_and_parens(self):
        comm, ppid, ticks, start = top.parse_stat(stat_line(42, "Web Content (x)", 7, 30, 12, 9001))
        self.assertEqual((comm, ppid, ticks, start), ("Web Content (x)", 7, 42, 9001))

    def test_total_ticks(self):
        self.assertEqual(top.total_ticks("cpu  1 2 3 4 5 0 0 0 0 0\ncpu0 1 1 1 1 1\n"), 15)

    def test_display_name_prefers_full_program_name(self):
        self.assertEqual(top.display_name("gnome-text-edit", "/usr/bin/gnome-text-editor\0--new\0"), "gnome-text-editor")
        # Short comm: keep it (a script run by python keeps the interpreter's name).
        self.assertEqual(top.display_name("python3", "/usr/bin/python3\0x.py\0"), "python3")
        # A comm that a program set itself is kept when the path doesn't match.
        self.assertEqual(top.display_name("Isolated Web Co", "/usr/lib/firefox/firefox\0-contentproc\0"), "Isolated Web Co")


class Frame(unittest.TestCase):
    def test_cpu_share_and_pid_reuse(self):
        prev = {1: {"pid": 1, "start": 5, "ticks": 100, "rss": 10, "uid": 1000, "name": "a"},
                2: {"pid": 2, "start": 6, "ticks": 50, "rss": 30, "uid": 0, "name": "b"}}
        cur = {1: {"pid": 1, "start": 5, "ticks": 150, "rss": 10, "uid": 1000, "name": "a"},
               # pid 2 was reused by a new process: no CPU from the old one
               2: {"pid": 2, "start": 99, "ticks": 500, "rss": 30, "uid": 0, "name": "c"}}
        f = top.frame(prev, cur, 1000, 1200, 1000, 5)
        self.assertEqual([(e["name"], e["cpu"], e["own"]) for e in f["cpu"]], [("a", 0.25, True), ("c", 0.0, False)])
        self.assertEqual([e["name"] for e in f["mem"]], ["c", "a"])

    def test_count_limits_both_lists(self):
        cur = {i: {"pid": i, "start": 1, "ticks": i, "rss": i, "uid": 0, "name": str(i)} for i in range(1, 20)}
        f = top.frame({}, cur, 0, 100, 0, 3)
        self.assertEqual(len(f["cpu"]), 3)
        self.assertEqual([e["pid"] for e in f["mem"]], [19, 18, 17])


class End(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.proc = self.dir.name
        os.mkdir(os.path.join(self.proc, "123"))
        with open(os.path.join(self.proc, "123", "stat"), "w") as f:
            f.write(stat_line(123, "game", 1, 1, 1, 777))
        self.sent = []

    def tearDown(self):
        self.dir.cleanup()

    def send(self, pid, sig):
        self.sent.append((pid, sig))

    def test_terminates_own_process_with_matching_start(self):
        self.assertEqual(top.end(123, 777, proc=self.proc, sender=self.send), 0)
        self.assertEqual(self.sent, [(123, signal.SIGTERM)])

    def test_force_sends_sigkill(self):
        self.assertEqual(top.end(123, 777, force=True, proc=self.proc, sender=self.send), 0)
        self.assertEqual(self.sent, [(123, signal.SIGKILL)])

    def test_reused_pid_is_left_alone(self):
        self.assertEqual(top.end(123, 778, proc=self.proc, sender=self.send), 2)
        self.assertEqual(self.sent, [])

    def test_gone_process(self):
        self.assertEqual(top.end(999, 777, proc=self.proc, sender=self.send), 2)

    def test_other_users_process_is_left_alone(self):
        real = os.getuid
        top.os.getuid = lambda: real() + 1
        try:
            self.assertEqual(top.end(123, 777, proc=self.proc, sender=self.send), 3)
        finally:
            top.os.getuid = real
        self.assertEqual(self.sent, [])

    def test_kill_command_line(self):
        self.assertEqual(top.main(["kill", "nope"]), 1)


class Real(unittest.TestCase):
    def test_snapshot_sees_this_process(self):
        snap = top.snapshot()
        self.assertIn(os.getpid(), snap)
        self.assertTrue(snap[os.getpid()]["rss"] > 0)


if __name__ == "__main__":
    unittest.main()
