"""Runs scripts/widget-install.sh and widget-remove.sh against local git repos.
Run: python3 tests/store_test.py"""

import json
import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INSTALL = os.path.join(ROOT, "scripts", "widget-install.sh")
REMOVE = os.path.join(ROOT, "scripts", "widget-remove.sh")


def write(path, text=""):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def manifest(wid, version="1.0.0"):
    return json.dumps({"id": wid, "name": wid, "version": version, "entry": "Main.qml", "shell": ">=0.1.0"})


def git_repo(path, files):
    for rel, text in files.items():
        write(os.path.join(path, rel), text)
    env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@e", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@e")
    for cmd in (["git", "init", "-q"], ["git", "add", "."], ["git", "commit", "-qm", "w"]):
        subprocess.run(cmd, cwd=path, check=True, env=env)


class Install(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name
        self.dest = self.d + "/widgets"

    def tearDown(self):
        self.tmp.cleanup()

    def run_install(self, *args):
        return subprocess.run(["sh", INSTALL] + list(args), capture_output=True, text=True)

    def test_installs_a_single_widget_repo(self):
        git_repo(self.d + "/repo", {"manifest.json": manifest("org.example.clock"), "Main.qml": "Item {}\n"})
        r = self.run_install("file://" + self.d + "/repo", self.dest)
        self.assertEqual(r.returncode, 0, r.stderr + r.stdout)
        self.assertIn("#installed org.example.clock " + self.dest + "/org.example.clock", r.stdout.splitlines())
        self.assertTrue(os.path.isfile(self.dest + "/org.example.clock/Main.qml"))
        self.assertFalse(os.path.exists(self.dest + "/org.example.clock/.git"), "no git metadata kept")
        with open(self.dest + "/org.example.clock/.sxm-source") as f:
            self.assertEqual(f.read().strip(), "file://" + self.d + "/repo")
        self.assertEqual([n for n in os.listdir(self.dest) if n.startswith(".")], [], "no temp folders left")

    def test_installs_every_widget_folder_of_a_collection(self):
        git_repo(self.d + "/repo", {
            "a/manifest.json": manifest("org.example.a"), "a/Main.qml": "",
            "b/manifest.json": manifest("org.example.b"), "b/Main.qml": "",
            "README.md": "",
        })
        r = self.run_install("file://" + self.d + "/repo", self.dest)
        self.assertEqual(r.returncode, 0, r.stderr + r.stdout)
        self.assertEqual(sorted(os.listdir(self.dest)), ["org.example.a", "org.example.b"])

    def test_refuses_bad_ids_and_builtin_names(self):
        git_repo(self.d + "/repo", {
            "a/manifest.json": manifest("org.sxmshell.clock"), "a/Main.qml": "",
            "b/manifest.json": manifest("../../evil"), "b/Main.qml": "",
            "c/manifest.json": manifest("org.example.ok"), "c/Main.qml": "",
        })
        r = self.run_install("file://" + self.d + "/repo", self.dest)
        lines = r.stdout.splitlines()
        self.assertIn("#error org.sxmshell.clock: built-in names are reserved", lines)
        self.assertTrue(any(l.startswith("#error ") and "evil" in l for l in lines), lines)
        self.assertEqual(os.listdir(self.dest), ["org.example.ok"])
        self.assertFalse(os.path.exists(self.d + "/evil"))

    def test_existing_widget_needs_update(self):
        git_repo(self.d + "/repo", {"manifest.json": manifest("org.example.clock"), "Main.qml": "new\n"})
        write(self.dest + "/org.example.clock/Main.qml", "old\n")
        r = self.run_install("file://" + self.d + "/repo", self.dest)
        self.assertIn("#error org.example.clock: already installed", r.stdout.splitlines())
        with open(self.dest + "/org.example.clock/Main.qml") as f:
            self.assertEqual(f.read(), "old\n")
        r = self.run_install("--update", "file://" + self.d + "/repo", self.dest)
        self.assertIn("#installed org.example.clock " + self.dest + "/org.example.clock", r.stdout.splitlines())
        with open(self.dest + "/org.example.clock/Main.qml") as f:
            self.assertEqual(f.read(), "new\n")

    def test_refuses_other_url_schemes_and_empty_repos(self):
        for url in ["ssh://host/x", "ext::sh -c touch% /tmp/pwned", "-uhoh", "http://example.com/x"]:
            r = self.run_install(url, self.dest)
            self.assertEqual(r.returncode, 2, url)
            self.assertIn("#error", r.stdout)
        git_repo(self.d + "/empty", {"README.md": "hi"})
        r = self.run_install("file://" + self.d + "/empty", self.dest)
        self.assertEqual(r.returncode, 4)
        self.assertIn("#error no widget (manifest.json) found", r.stdout.splitlines())

    def test_unreachable_repo(self):
        r = self.run_install("file://" + self.d + "/nothing-here", self.dest)
        self.assertEqual(r.returncode, 3)
        self.assertTrue(r.stdout.startswith("#error could not download"), r.stdout)


class Remove(unittest.TestCase):
    def test_removes_only_a_widget_folder(self):
        with tempfile.TemporaryDirectory() as d:
            write(d + "/widgets/org.example.a/Main.qml", "")
            write(d + "/keep.txt", "")
            for bad in ["..", "../keep.txt", "", "org.example.a/.."]:
                r = subprocess.run(["sh", REMOVE, d + "/widgets", bad], capture_output=True, text=True)
                self.assertEqual(r.returncode, 2, bad)
            self.assertTrue(os.path.exists(d + "/keep.txt"))
            r = subprocess.run(["sh", REMOVE, d + "/widgets", "org.example.a"], capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertFalse(os.path.exists(d + "/widgets/org.example.a"))


if __name__ == "__main__":
    unittest.main(verbosity=1)
