"""scripts/sxm-report.py: the bug report hides what is personal and still
gets written when parts of the system are missing.
Run: python3 tests/report_test.py"""

import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPT = os.path.join(ROOT, "scripts", "sxm-report.py")

spec = importlib.util.spec_from_file_location("sxm_report", SCRIPT)
R = importlib.util.module_from_spec(spec)
spec.loader.exec_module(R)


def m(s):
    return R.mask(s, user="enes", host="enes-pc", home="/home/enes")


class Mask(unittest.TestCase):
    def test_passwords_and_tokens(self):
        for line in ['password=hunter22', 'PASSWORD: hunter22', '"psk": "hunter22"',
                     'api_key=hunter22', 'Authorization: Bearer abcdefghijklmnop']:
            self.assertNotIn("hunter22", m(line), line)
        self.assertNotIn("abcdefghijklmnop", m("Authorization: Bearer abcdefghijklmnop"))

    def test_named_tokens_and_keys(self):
        # Fake values in the shapes real ones have.
        lines = {
            "access_token=hunter22aa": "hunter22aa",
            "GITHUB_TOKEN: hunter22bb": "hunter22bb",
            "x-api-key: hunter22cc": "hunter22cc",
            '{"refresh_token": "hunter22dd"}': "hunter22dd",
            "token ghp_" + "A1b2C3d4E5f6G7h8I9j0K1l2": "ghp_",
            "key AKIA" + "ABCDEFGHIJKLMNOP": "AKIAABCD",
            "sk-ant-" + "abcdefghijklmnop1234": "abcdefghijklmnop1234",
            "jwt eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0In0.SflKxwRJSMeKKF2Q": "SflKxwRJSMeKKF2Q",  # secret-scan: allow
            "clone https://enes:hunter22ee@github.com/x/y.git": "hunter22ee",  # secret-scan: allow
            "remote https://hunter22ff@github.com/x/y.git": "hunter22ff",
        }
        for line, secret in lines.items():
            self.assertNotIn(secret, m(line), line)
        self.assertIn("github.com/x/y.git", m("clone https://enes:hunter22ee@github.com/x/y.git"))  # secret-scan: allow

    def test_private_key_block(self):
        key = "-----BEGIN OPENSSH PRIVATE KEY-----\nb3BlbnNzaC1rZXktdjEAAAAA\nAAAAABG5vbmUAAAAEbm9uZQ\n-----END OPENSSH PRIVATE KEY-----"  # secret-scan: allow
        out = m("before\n" + key + "\nafter")
        self.assertNotIn("b3BlbnNzaC1rZXktdjEAAAAA", out)
        self.assertNotIn("AAAAABG5vbmUAAAAEbm9uZQ", out)
        self.assertEqual(out, "before\n<private key>\nafter")

    def test_ordinary_words_stay(self):
        for line in ("author: Enes's cat", "keyboard_layout=tr", "token_count 5", "passed 12 tests"):
            self.assertEqual(R.mask(line, user="x", host="y", home="/home/x"), line)

    def test_addresses(self):
        out = m("from 192.168.1.42 mac aa:bb:cc:dd:ee:ff mail me@example.com v6 fe80::1:2:3:4")
        for bit in ("192.168.1.42", "aa:bb:cc:dd:ee:ff", "me@example.com", "fe80::1:2:3:4"):
            self.assertNotIn(bit, out)
        self.assertIn("127.0.0.1", m("listening on 127.0.0.1"))

    def test_user_home_host(self):
        out = m("/home/enes/.config/sxmshell crashed for enes on enes-pc")
        self.assertNotIn("enes", out.replace("<user>", "").replace("<host>", ""))
        self.assertIn("~/.config/sxmshell", out)

    def test_url_query_and_long_keys(self):
        out = m("GET https://api.example.org/v1/x?key=SECRET123&city=Izmir and a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8")
        self.assertNotIn("SECRET123", out)
        self.assertNotIn("a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8", out)
        self.assertIn("https://api.example.org/v1/x", out)

    def test_wifi_name(self):
        self.assertNotIn("EvimWifi", m("connected to SSID 'EvimWifi'"))

    def test_plain_log_lines_stay(self):
        line = "WARN qml: Settings.qml:120: TypeError: Cannot read property 'width' of null"
        self.assertEqual(m(line), line)

    def test_config(self):
        cfg = {"weather": {"location": "Izmir", "units": "metric"}, "phone": {"device": "abc"},
               "session": {"displayName": "Enes", "avatar": "/x.png", "lock": True},
               "net": {"password": "x"}, "bar": {"height": 36}}
        out = R.mask_config(cfg)
        self.assertEqual(out["weather"]["location"], "<hidden>")
        self.assertEqual(out["weather"]["units"], "metric")
        self.assertEqual(out["phone"]["device"], "<hidden>")
        self.assertEqual(out["session"]["displayName"], "<hidden>")
        self.assertTrue(out["session"]["lock"])
        self.assertEqual(out["net"]["password"], "<hidden>")
        self.assertEqual(out["bar"]["height"], 36)


class Build(unittest.TestCase):
    def test_broken_section_does_not_stop_report(self):
        def boom():
            raise RuntimeError("x")
        text = R.build([("Fine", lambda: "ok from 10.0.0.5"), ("Broken", boom)], user="u1x", host="h1x", home="/nowhere")
        self.assertIn("ok from <ip>", text)
        self.assertIn("this part failed", text)

    def test_size_cap(self):
        text = R.build([("Big", lambda: "x " * 200000)], user="u1x", host="h1x", home="/nowhere")
        self.assertLessEqual(len(text.encode()), R.MAX_BYTES + 100)

    def test_runs_on_a_bare_system(self):
        with tempfile.TemporaryDirectory() as home:
            os.makedirs(os.path.join(home, ".config", "sxmshell"))
            with open(os.path.join(home, ".config", "sxmshell", "config.json"), "w") as f:
                json.dump({"weather": {"location": "Izmir"}}, f)
            env = {"HOME": home, "PATH": "/usr/bin:/bin", "XDG_RUNTIME_DIR": home, "USER": "nobodyx"}
            p = subprocess.run([sys.executable, SCRIPT, "--no-copy"], env=env, capture_output=True, text=True, timeout=120)
            self.assertEqual(p.returncode, 0, p.stderr)
            saved = [l for l in p.stdout.splitlines() if l.startswith("saved\t")]
            self.assertEqual(len(saved), 1)
            path = saved[0].split("\t")[1]
            self.assertTrue(path.startswith(os.path.join(home, ".cache", "sxmshell", "reports")))
            with open(path) as f:
                text = f.read()
            self.assertIn("SxMshell bug report", text)
            self.assertNotIn("Izmir", text)
            self.assertIn("copied\t0", p.stdout)
            self.assertEqual(oct(os.stat(path).st_mode & 0o777), "0o600")


if __name__ == "__main__":
    unittest.main()
