"""scripts/sxmshell-doctor.sh: one line per check, problems found without
changing anything. Run: python3 tests/doctor_test.py"""

import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCTOR = os.path.join(ROOT, "scripts", "sxmshell-doctor.sh")


class Doctor(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = self.tmp.name
        self.bin = os.path.join(self.home, "bin")
        os.makedirs(self.bin)
        self.tool("qs", "echo 'quickshell 0.2.1'")
        self.tool("hyprctl", "exit 0")

    def tearDown(self):
        self.tmp.cleanup()

    def tool(self, name, body):
        p = os.path.join(self.bin, name)
        with open(p, "w") as f:
            f.write("#!/bin/sh\n" + body + "\n")
        os.chmod(p, 0o755)

    def config(self, text):
        d = os.path.join(self.home, ".config", "sxmshell")
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "config.json"), "w") as f:
            f.write(text)

    def run_doctor(self, *args, **env):
        e = {"HOME": self.home, "PATH": self.bin + ":/usr/bin:/bin"}
        e.update(env)
        p = subprocess.run(["bash", DOCTOR] + list(args), env=e, capture_output=True, text=True)
        lines = {}
        for line in p.stdout.splitlines():
            parts = line.split("\t")
            if len(parts) == 3:
                lines[parts[1]] = (parts[0], parts[2])
        return p, lines

    def test_lines_and_version(self):
        p, lines = self.run_doctor("--plain", HYPRLAND_INSTANCE_SIGNATURE="x")
        self.assertEqual(lines["qs"][0], "ok")
        self.assertEqual(lines["quickshell version"], ("ok", "quickshell 0.2.1"))
        self.assertEqual(lines["Hyprland session"][0], "ok")
        # --plain: the lines only, no summary.
        for line in p.stdout.splitlines():
            self.assertEqual(len(line.split("\t")), 3, line)

    def test_missing_quickshell_fails(self):
        os.remove(os.path.join(self.bin, "qs"))
        p, lines = self.run_doctor("--plain", PATH=self.bin + ":/bin:/usr/bin")
        if lines["qs"][0] == "ok":
            self.skipTest("qs is installed on this machine")
        self.assertEqual(lines["qs"][0], "fail")
        self.assertEqual(p.returncode, 2)

    def test_broken_config(self):
        self.config('{"bar": {"height": 40,}}')
        p, lines = self.run_doctor()
        if "config.json" not in lines:
            self.skipTest("no python3")
        self.assertEqual(lines["config.json"][0], "fail")
        self.assertEqual(p.returncode, 2)
        self.assertIn("missing", p.stdout.splitlines()[-1])

    def test_good_config_and_links(self):
        self.config('{"bar": {"height": 40}}')
        os.makedirs(os.path.join(self.home, ".local", "bin"))
        for name in ("sxm-cat", "sxmshell-doctor"):
            os.symlink(DOCTOR, os.path.join(self.home, ".local", "bin", name))
        _, lines = self.run_doctor("--plain")
        if "config.json" in lines:
            self.assertEqual(lines["config.json"], ("ok", "valid"))
        self.assertEqual(lines["~/.local/bin/sxmshell-doctor"][0], "ok")
        self.assertEqual(lines["~/.local/bin/sxm-cat"][0], "ok")

    def test_hyprland_config_without_the_shell(self):
        d = os.path.join(self.home, ".config", "hypr")
        os.makedirs(d)
        with open(os.path.join(d, "hyprland.lua"), "w") as f:
            f.write("-- nothing here\n")
        _, lines = self.run_doctor("--plain")
        self.assertEqual(lines["Hyprland config"][0], "warn")

    def test_changes_nothing(self):
        before = sorted(os.listdir(self.home))
        self.run_doctor()
        self.assertEqual(sorted(os.listdir(self.home)), before)


    def test_network_and_bluetooth(self):
        # Both stacks up: two ok lines.
        self.tool("nmcli", 'echo running')
        self.tool("bluetoothctl", "exit 0")
        self.tool("systemctl", "exit 0")
        self.tool("rfkill", "printf '0: hci0: Bluetooth\\n\\tSoft blocked: no\\n\\tHard blocked: no\\n'")
        _, lines = self.run_doctor("--plain")
        self.assertEqual(lines["NetworkManager"][0], "ok")
        self.assertEqual(lines["bluetooth service"][0], "ok")
        self.assertNotIn("bluetooth rfkill", lines)
        # NetworkManager stopped, bluetooth stopped, adapter soft blocked.
        self.tool("nmcli", 'echo stopped')
        self.tool("systemctl", "exit 3")
        self.tool("rfkill", "printf '0: hci0: Bluetooth\\n\\tSoft blocked: yes\\n\\tHard blocked: no\\n'")
        _, lines = self.run_doctor("--plain")
        self.assertEqual(lines["NetworkManager"][0], "warn")
        self.assertIn("enable --now NetworkManager", lines["NetworkManager"][1])
        self.assertEqual(lines["bluetooth service"][0], "warn")
        self.assertEqual(lines["bluetooth rfkill"][0], "warn")
        self.assertIn("rfkill unblock bluetooth", lines["bluetooth rfkill"][1])

if __name__ == "__main__":
    unittest.main()
