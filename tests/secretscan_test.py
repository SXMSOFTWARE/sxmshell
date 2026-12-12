"""scripts/dev/secret-scan.py: finds key-shaped strings, says where and what
kind, never prints the value. Run: python3 tests/secretscan_test.py"""

import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCAN = os.path.join(ROOT, "scripts", "dev", "secret-scan.py")


class Scan(unittest.TestCase):
    def scan(self, text):
        with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False) as f:
            f.write(text)
        try:
            return subprocess.run(["python3", SCAN, f.name], capture_output=True, text=True)
        finally:
            os.unlink(f.name)

    def test_finds_without_printing_the_value(self):
        fake = "ghp_" + "Z" * 36
        r = self.scan("ok\ntoken = " + fake + "\n")
        self.assertEqual(r.returncode, 1)
        self.assertIn(":2: GitHub token", r.stdout)
        self.assertNotIn(fake, r.stdout + r.stderr)

    def test_private_key_and_url_password(self):
        r = self.scan("-----BEGIN " + "OPENSSH PRIVATE KEY-----\nhttps://u:" + "longpass1@example.com/x\n")
        self.assertIn("private key", r.stdout)
        self.assertIn("password in a URL", r.stdout)

    def test_placeholders_words_and_the_allow_marker(self):
        r = self.scan('password = "changeme"\ntext: "Wrong password" : "Password"\n'
                      'key = "ghp_' + "Z" * 36 + '"  # secret-scan: ' + 'allow\n')
        self.assertEqual(r.returncode, 0, r.stdout)

    def test_the_repository_is_clean(self):
        r = subprocess.run(["python3", SCAN], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout)


if __name__ == "__main__":
    unittest.main(verbosity=1)
