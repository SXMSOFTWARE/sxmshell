"""scripts/phone.sh check / start / restart: why no phone shows up, and
starting kdeconnectd where Hyprland does not. Run: python3 tests/phone_test.py"""

import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PHONE = os.path.join(ROOT, "scripts", "phone.sh")
DOCTOR = os.path.join(ROOT, "scripts", "sxmshell-doctor.sh")

SS_KDE = 'UNCONN 0 0 0.0.0.0:1716 0.0.0.0:* users:(("kdeconnectd",pid=901,fd=21))'
SS_GJS = 'UNCONN 0 0 *:1716 *:* users:(("gjs",pid=1200,fd=40))'
ROUTE = "1.1.1.1 via 192.168.1.1 dev wlan0 src 192.168.1.20 uid 1000"


class Phone(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = self.tmp.name
        self.bin = os.path.join(self.home, "bin")
        self.log = os.path.join(self.home, "log")
        os.makedirs(self.bin)
        self.ufw = os.path.join(self.home, "ufw.conf")
        self.tool("kdeconnect-cli", 'echo "kdeconnect-cli $*" >> "$LOG"')
        self.tool("setsid", 'echo "setsid $*" >> "$LOG"')
        self.tool("firewall-cmd", "exit 1")
        self.state(daemon=True, ss=SS_KDE, active="", route=ROUTE)

    def tearDown(self):
        self.tmp.cleanup()

    def tool(self, name, body):
        p = os.path.join(self.bin, name)
        with open(p, "w") as f:
            f.write("#!/bin/sh\n" + body + "\n")
        os.chmod(p, 0o755)

    def state(self, daemon, ss, active, route):
        # pgrep finds kdeconnectd while a file says it runs; pkill removes it.
        run = os.path.join(self.home, "running")
        if daemon:
            open(run, "w").close()
        elif os.path.exists(run):
            os.remove(run)
        self.tool("pgrep", '[ -e "%s" ]' % run)
        self.tool("pkill", 'echo "pkill $*" >> "$LOG"; rm -f "%s"' % run)
        self.tool("ss", "printf '%%s\\n' '%s'" % ss if ss else "exit 0")
        self.tool("systemctl", 'for a; do last=$a; done; case " %s " in *" $last "*) exit 0 ;; esac; exit 3' % active)
        self.tool("ip", "echo '%s'" % route)

    def run_phone(self, *args):
        env = {"HOME": self.home, "PATH": self.bin + ":/usr/bin:/bin", "LOG": self.log,
               "SXM_UFW_CONF": self.ufw, "SXM_KDECONNECTD": os.path.join(self.bin, "kdeconnectd-here")}
        p = subprocess.run(["sh", PHONE] + list(args), env=env, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stderr)
        return p.stdout

    def checks(self):
        out = {}
        for line in self.run_phone("check").splitlines():
            f = line.split("\t")
            self.assertEqual(f[0], "check", line)
            out[f[1]] = f[2]
        return out

    def logged(self):
        if not os.path.exists(self.log):
            return ""
        with open(self.log) as f:
            return f.read()

    def test_all_good(self):
        c = self.checks()
        self.assertEqual(c, {"cli": "1", "daemon": "1", "udp": "kdeconnectd", "firewall": "none",
                             "address": "192.168.1.20", "iface": "wlan0"})

    def test_not_installed(self):
        os.remove(os.path.join(self.bin, "kdeconnect-cli"))
        if subprocess.run(["sh", "-c", "command -v kdeconnect-cli"], env={"PATH": "/usr/bin:/bin"}).returncode == 0:
            self.skipTest("kdeconnect-cli is installed on this machine")
        self.assertEqual(self.checks(), {"cli": "0"})
        self.assertEqual(self.run_phone("start").strip(), "missing")

    def test_port_held_by_another_program(self):
        self.state(daemon=True, ss=SS_GJS, active="", route=ROUTE)
        self.assertEqual(self.checks()["udp"], "gjs")
        self.state(daemon=True, ss="", active="", route=ROUTE)
        self.assertEqual(self.checks()["udp"], "none")

    def test_firewalls(self):
        # ufw's service runs while ufw itself is disabled: not a firewall.
        with open(self.ufw, "w") as f:
            f.write("ENABLED=no\n")
        self.state(daemon=True, ss=SS_KDE, active="ufw", route=ROUTE)
        self.assertEqual(self.checks()["firewall"], "none")
        with open(self.ufw, "w") as f:
            f.write("ENABLED=yes\n")
        self.assertEqual(self.checks()["firewall"], "ufw")
        self.state(daemon=True, ss=SS_KDE, active="firewalld", route=ROUTE)
        self.assertEqual(self.checks()["firewall"], "firewalld")
        # firewalld already lets KDE Connect in.
        self.tool("firewall-cmd", "exit 0")
        self.assertEqual(self.checks()["firewall"], "none")
        self.state(daemon=True, ss=SS_KDE, active="nftables", route=ROUTE)
        self.assertEqual(self.checks()["firewall"], "nftables")

    def test_vpn_route(self):
        self.state(daemon=True, ss=SS_KDE, active="", route="1.1.1.1 dev wg0-mullvad table 1836518 src 10.64.3.7 uid 1000")
        c = self.checks()
        self.assertEqual(c["iface"], "wg0-mullvad")
        self.assertEqual(c["address"], "10.64.3.7")

    def test_start_runs_the_daemon_once(self):
        self.assertEqual(self.run_phone("start").strip(), "running")
        self.assertNotIn("setsid", self.logged())
        self.state(daemon=False, ss="", active="", route=ROUTE)
        self.tool("kdeconnectd-here", "exit 0")
        self.assertEqual(self.run_phone("start").strip(), "started")
        self.assertIn("setsid -f " + os.path.join(self.bin, "kdeconnectd-here"), self.logged())

    def test_start_falls_back_to_dbus(self):
        self.state(daemon=False, ss="", active="", route=ROUTE)
        if subprocess.run(["sh", "-c", "command -v kdeconnectd"], env={"PATH": "/usr/bin:/bin"}).returncode == 0:
            self.skipTest("kdeconnectd is in PATH on this machine")
        self.assertEqual(self.run_phone("start").strip(), "asked")
        self.assertIn("kdeconnect-cli --refresh", self.logged())

    def test_restart_stops_then_starts(self):
        self.tool("kdeconnectd-here", "exit 0")
        self.assertEqual(self.run_phone("restart").strip(), "started")
        log = self.logged()
        self.assertIn("pkill -x -u", log)
        self.assertLess(log.index("pkill"), log.index("setsid"))

    def test_doctor_names_the_firewall(self):
        with open(self.ufw, "w") as f:
            f.write("ENABLED=yes\n")
        self.state(daemon=True, ss=SS_GJS, active="ufw", route=ROUTE)
        for name in ("qs", "hyprctl"):
            self.tool(name, "exit 0")
        env = {"HOME": self.home, "PATH": self.bin + ":/usr/bin:/bin", "LOG": self.log, "SXM_UFW_CONF": self.ufw}
        p = subprocess.run(["bash", DOCTOR, "--plain"], env=env, capture_output=True, text=True)
        lines = {f[1]: (f[0], f[2]) for f in (l.split("\t") for l in p.stdout.splitlines()) if len(f) == 3}
        self.assertEqual(lines["kdeconnectd"][0], "ok")
        self.assertEqual(lines["kdeconnect port"][0], "warn")
        self.assertIn("gjs", lines["kdeconnect port"][1])
        self.assertEqual(lines["firewall"][0], "warn")
        self.assertIn("sudo ufw allow 1714:1764/udp", lines["firewall"][1])
        # A phone that gets through: no firewall line.
        self.tool("kdeconnect-cli", 'case "$*" in *--id-only*) echo 4d1a9c ;; esac')
        p = subprocess.run(["bash", DOCTOR, "--plain"], env=env, capture_output=True, text=True)
        self.assertNotIn("\tfirewall\t", p.stdout)


    def devices(self):
        return [l.split("\t") for l in self.run_phone("list").splitlines() if l.startswith("dev\t")]

    def test_list_reads_english_state_under_a_turkish_desktop(self):
        # kdeconnect-cli prints its state in the desktop's language unless
        # LANGUAGE asks for English.
        self.tool("gdbus", "exit 1")
        self.tool("kdeconnect-cli", """case "$*" in
  *--id-only*) exit 0 ;;
  -l) case $LANGUAGE in en*) echo '- Enes Telefon: 4d1a9c (paired and reachable) via 192.168.1.5' ;;
      *) echo '- Enes Telefon: 4d1a9c (eşleşmiş ve erişilebilir) 192.168.1.5 üzerinden' ;; esac ;;
esac""")
        self.assertEqual(self.devices(), [["dev", "4d1a9c", "Enes Telefon", "1", "1", "-1", "0"]])

    def test_list_trusts_available_ids_in_any_language(self):
        # Even if the state stays translated, -a --id-only lists the phone.
        self.tool("gdbus", "exit 1")
        self.tool("kdeconnect-cli", """case "$*" in
  *--id-name-only*) echo 4d1a9c Enes Telefon ;;
  -l) echo '- Enes Telefon: 4d1a9c (eşleşmiş ve erişilebilir) 192.168.1.5 üzerinden'
      echo '- Tablet: 77aa (eşleşmiş)' ;;
esac""")
        self.assertEqual(self.devices(), [["dev", "4d1a9c", "Enes Telefon", "1", "1", "-1", "0"],
                                          ["dev", "77aa", "Tablet", "0", "0", "-1", "0"]])

    def test_list_reads_lines_that_say_how_the_phone_is_connected(self):
        # kdeconnect-cli since 24.x: "(paired and reachable) via <address>".
        self.tool("gdbus", "exit 1")
        self.tool("kdeconnect-cli", """case "$*" in
  *--id-only*) exit 0 ;;
  -l) echo '- Redmi Note 12: _3f2a_91c0_ (paired and reachable) via 192.168.1.5'
      echo '- Eski: 77aa (paired)' ;;
esac""")
        self.assertEqual(self.devices(), [["dev", "_3f2a_91c0_", "Redmi Note 12", "1", "1", "-1", "0"],
                                          ["dev", "77aa", "Eski", "1", "0", "-1", "0"]])

    def test_list_shows_an_available_phone_whose_line_did_not_read(self):
        self.tool("gdbus", "exit 1")
        self.tool("kdeconnect-cli", """case "$*" in
  *--id-name-only*) echo '9b9b Enes Telefon' ;;
  -l) echo 'Something new: 9b9b [whatever]' ;;
esac""")
        self.assertEqual(self.devices(), [["dev", "9b9b", "Enes Telefon", "1", "1", "-1", "0"]])

if __name__ == "__main__":
    unittest.main()
