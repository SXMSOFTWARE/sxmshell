"""scripts/record.sh and scripts/ocr.sh with fake tools on PATH (each fake
writes the arguments it got to a log). Run: python3 tests/tools_test.py"""

import os
import re
import signal
import time
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPTS = os.path.join(ROOT, "scripts")


class Fakes:
    def __init__(self):
        self.dir = tempfile.mkdtemp()
        self.bin = os.path.join(self.dir, "bin")
        os.mkdir(self.bin)
        self.log = os.path.join(self.dir, "log")
        open(self.log, "w").close()
        # Basic tools the scripts use, from the real system.
        for t in ("sh", "dirname", "mkdir", "grep", "tr", "printf", "cat", "tail", "head", "date", "rm", "kill", "sleep"):
            p = shutil.which(t)
            if p:
                os.symlink(p, os.path.join(self.bin, t))

    def tool(self, name, body="exit 0"):
        p = os.path.join(self.bin, name)
        with open(p, "w") as f:
            f.write("#!/bin/sh\necho \"%s $*\" >> %s\n%s\n" % (name, self.log, body))
        os.chmod(p, 0o755)

    def run(self, script, *args):
        env = {"PATH": self.bin, "HOME": self.dir}
        r = subprocess.run([os.path.join(SCRIPTS, script)] + list(args), env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=20)
        with open(self.log) as f:
            return r, f.read()

    def close(self):
        shutil.rmtree(self.dir)


class Record(unittest.TestCase):
    def setUp(self):
        self.f = Fakes()
        self.out = os.path.join(self.f.dir, "Videos", "R", "a.mp4")

    def tearDown(self):
        self.f.close()

    def test_region_with_audio(self):
        self.f.tool("slurp", "echo '10,20 300x200'")
        self.f.tool("wf-recorder")
        r, log = self.f.run("record.sh", "region", "DP-1", "alsa_output.x.monitor", self.out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("wf-recorder -f %s -g 10,20 300x200 --audio=alsa_output.x.monitor" % self.out, log)
        self.assertTrue(os.path.isdir(os.path.dirname(self.out)))

    def test_screen_without_audio(self):
        self.f.tool("wf-recorder")
        r, log = self.f.run("record.sh", "screen", "DP-1", "", self.out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("wf-recorder -f %s -o DP-1\n" % self.out, log)
        self.assertNotIn("slurp", log)

    def test_says_when_it_records(self):
        # The shell starts its clock on "#recording", not before (picking
        # a region can take a while).
        self.f.tool("slurp", "echo '10,20 300x200'")
        self.f.tool("wf-recorder")
        r, _ = self.f.run("record.sh", "region", "", "", self.out)
        self.assertIn("#recording", r.stdout)

    def test_screen_picks_an_output_when_none_given(self):
        # With two monitors wf-recorder would ask on stdin and hang.
        self.f.tool("slurp", 'if [ "$1" = -o ]; then echo HDMI-A-1; else exit 1; fi')
        self.f.tool("wf-recorder")
        r, log = self.f.run("record.sh", "screen", "", "", self.out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("slurp -o -f %o", log)
        self.assertIn("-o HDMI-A-1", log)

    def test_records_without_sound_when_the_sound_fails(self):
        self.f.tool("slurp", "echo '0,0 10x10'")
        self.f.tool("wf-recorder", 'case "$*" in *--audio*) echo "Failed to connect to audio" >&2; exit 1 ;; esac')
        r, log = self.f.run("record.sh", "region", "", "bad.monitor", self.out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(log.count("wf-recorder -f"), 2, log)
        self.assertIn("#noaudio", r.stdout)

    def test_pulse_backend_where_wf_recorder_has_several(self):
        self.f.tool("slurp", "echo '0,0 10x10'")
        self.f.tool("wf-recorder", 'case "$1" in --help) echo "  --audio-backend   pipewire or pulse" ;; esac')
        r, log = self.f.run("record.sh", "region", "", "x.monitor", self.out)
        self.assertIn("--audio-backend=pulse --audio=x.monitor", log)

    def test_sigint_to_the_recorder_finishes(self):
        # How the shell stops it: SIGINT to wf-recorder, the script's child.
        self.f.tool("wf-recorder", "trap 'echo got-int >> %s; exit 0' INT; echo ready >> %s; while :; do sleep 0.05; done" % (self.f.log, self.f.log))
        env = {"PATH": self.f.bin, "HOME": self.f.dir}
        p = subprocess.Popen([os.path.join(SCRIPTS, "record.sh"), "screen", "DP-1", "", self.out], env=env,
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE, stdin=subprocess.DEVNULL, text=True)
        self.assertEqual(p.stdout.readline().strip(), "#recording")
        child = ""
        for _ in range(50):
            child = subprocess.run(["pgrep", "-P", str(p.pid), "-f", "wf-recorder"], capture_output=True, text=True).stdout.split()
            with open(self.f.log) as f:
                ready = "ready" in f.read()
            if child and ready:
                break
            time.sleep(0.05)
        self.assertTrue(child, "wf-recorder not running")
        os.kill(int(child[0]), signal.SIGINT)
        self.assertEqual(p.wait(timeout=5), 0)
        p.stdout.close()
        p.stderr.close()
        with open(self.f.log) as f:
            self.assertIn("got-int", f.read())

    def test_region_size_is_made_even(self):
        # The H.264 encoder refuses odd widths and heights.
        self.f.tool("slurp", "echo '11,21 301x199'")
        self.f.tool("wf-recorder")
        r, log = self.f.run("record.sh", "region", "", "", self.out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("-g 11,21 300x198", log)

    def test_failure_is_logged_and_shown(self):
        self.f.tool("wf-recorder", "echo 'failed to open output' >&2; exit 1")
        r, log = self.f.run("record.sh", "screen", "DP-1", "", self.out)
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("failed to open output", r.stderr)
        with open(os.path.join(self.f.dir, ".cache", "sxmshell", "record.log")) as f:
            saved = f.read()
        self.assertIn("failed to open output", saved)
        self.assertIn("-o DP-1", saved)

    def test_area_picked_by_the_shell(self):
        # The shell draws its own picker and passes "X,Y WxH" (no slurp).
        self.f.tool("wf-recorder")
        r, log = self.f.run("record.sh", "area", "1925,41 801x601", "", self.out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("-g 1925,41 800x600", log)
        self.assertNotIn("slurp", log)

    def test_cancelled_region(self):
        self.f.tool("slurp", "exit 1")
        self.f.tool("wf-recorder")
        r, log = self.f.run("record.sh", "region", "", "", self.out)
        self.assertEqual(r.returncode, 2)
        self.assertNotIn("wf-recorder", log)

    def test_missing_recorder(self):
        r, _ = self.f.run("record.sh", "screen", "", "", self.out)
        self.assertEqual(r.returncode, 3)
        self.assertIn("wf-recorder", r.stderr)


class Ocr(unittest.TestCase):
    def setUp(self):
        self.f = Fakes()
        self.f.tool("grim", "echo PNG")
        self.f.tool("wl-copy", "cat >/dev/null")
        self.f.tool("slurp", "echo '0,0 10x10'")

    def tearDown(self):
        self.f.close()

    def tess(self, langs, text):
        self.f.tool("tesseract", 'if [ "$1" = --list-langs ]; then printf "List of available languages (%d):\\n' + langs.replace("\n", "\\n") + '\\n"; exit 0; fi\ncat >/dev/null; printf "' + text + '"')

    def test_turkish_and_english_when_both_installed(self):
        self.tess("eng\nosd\ntur", "Merhaba d\\303\\274nya\\n")
        r, log = self.f.run("ocr.sh")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("tesseract - - -l tur+eng", log)
        self.assertIn("wl-copy", log)
        self.assertIn("Merhaba", r.stdout)

    def test_english_only(self):
        self.tess("eng\nosd", "Hello")
        r, log = self.f.run("ocr.sh")
        self.assertIn("-l eng", log)

    def test_no_text_found(self):
        self.tess("eng", "  \\n")
        r, log = self.f.run("ocr.sh")
        self.assertEqual(r.returncode, 5)
        self.assertNotIn("wl-copy", log)

    def test_cancelled(self):
        self.tess("eng", "x")
        self.f.tool("slurp", "exit 1")
        r, log = self.f.run("ocr.sh")
        self.assertEqual(r.returncode, 2)
        self.assertNotIn("grim", log)

    def test_missing_tesseract(self):
        r, _ = self.f.run("ocr.sh")
        self.assertEqual(r.returncode, 3)
        self.assertIn("tesseract", r.stderr)


class GameScan(unittest.TestCase):
    """The game check in services/GameMode.qml runs as sh -c "...": pgrep -f
    must not find that sh itself (its command line holds the patterns)."""

    def test_no_game_found_when_none_runs(self):
        with open(os.path.join(ROOT, "services", "GameMode.qml")) as f:
            qml = f.read()
        m = re.search(r'command: \["sh", "-c", "(.*?)"\]', qml)
        self.assertIsNotNone(m)
        if not shutil.which("pgrep"):
            self.skipTest("pgrep missing")
        r = subprocess.run(["sh", "-c", m.group(1)], capture_output=True, timeout=10)
        self.assertNotEqual(r.returncode, 0, "the scan found itself as a game")



class WallpaperScript(unittest.TestCase):
    def setUp(self):
        self.f = Fakes()
        self.f.tool("swww")
        self.pic = os.path.join(self.f.dir, "sea.jpg")
        open(self.pic, "w").close()

    def tearDown(self):
        self.f.close()

    def test_full_path_goes_to_swww(self):
        r, log = self.f.run("wallpaper.sh", self.pic, "fade", "0.5,0.5", "")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("swww img " + self.pic + " --transition-type fade", log)

    def test_anything_but_a_full_path_is_refused(self):
        for bad in ("-o", "--help", "sea.jpg"):
            r, log = self.f.run("wallpaper.sh", bad, "fade", "0.5,0.5", "")
            self.assertEqual(r.returncode, 4, bad)
            self.assertNotIn("swww img", log, bad)



class ShellMem(unittest.TestCase):
    """scripts/dev/shell-mem.py samples a process's memory from /proc."""

    def run_it(self, *args):
        return subprocess.run(["python3", os.path.join(SCRIPTS, "dev", "shell-mem.py"), *args],
                              capture_output=True, text=True, timeout=30)

    def test_samples_a_given_process(self):
        csv = os.path.join(tempfile.mkdtemp(), "mem.csv")
        r = self.run_it("0.2", "--every", "0.1", "--pid", str(os.getpid()), "--csv", csv)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertRegex(r.stdout, r"(pss|rss): lowest [0-9.]+ MB, average [0-9.]+ MB, highest [0-9.]+ MB \(\d+ samples\)")
        with open(csv) as f:
            lines = f.read().splitlines()
        self.assertEqual(lines[0], "seconds,rss_kib,pss_kib")
        self.assertGreaterEqual(len(lines), 2)

    def test_gone_process(self):
        p = subprocess.Popen(["true"])
        p.wait()
        r = self.run_it("0", "--pid", str(p.pid))
        self.assertEqual(r.returncode, 1)


class SelfUpdate(unittest.TestCase):
    """scripts/self-update.sh in a throwaway clone of a throwaway remote."""

    def git(self, cwd, *args):
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t", GIT_CONFIG_GLOBAL="/dev/null")
        subprocess.run(["git", "-C", cwd] + list(args), check=True, capture_output=True, env=env)

    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.remote = os.path.join(self.tmp, "remote.git")
        self.work = os.path.join(self.tmp, "work")
        self.clone = os.path.join(self.tmp, "clone")
        subprocess.run(["git", "init", "-q", "--bare", "-b", "main", self.remote], check=True)
        subprocess.run(["git", "init", "-q", "-b", "main", self.work], check=True)
        os.makedirs(os.path.join(self.work, "scripts"))
        shutil.copy(os.path.join(SCRIPTS, "self-update.sh"), os.path.join(self.work, "scripts"))
        self.git(self.work, "add", ".")
        self.git(self.work, "commit", "-qm", "one")
        self.git(self.work, "push", "-q", self.remote, "main")
        subprocess.run(["git", "clone", "-q", self.remote, self.clone], check=True)
        # A hook in the checkout must not run on update.
        self.marker = os.path.join(self.tmp, "hook-ran")
        hook = os.path.join(self.clone, ".git", "hooks", "post-merge")
        with open(hook, "w") as f:
            f.write("#!/bin/sh\ntouch %s\n" % self.marker)
        os.chmod(hook, 0o755)
        with open(os.path.join(self.work, "new.txt"), "w") as f:
            f.write("x\n")
        self.git(self.work, "add", ".")
        self.git(self.work, "commit", "-qm", "two")
        self.git(self.work, "push", "-q", self.remote, "main")

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def run_update(self, cmd):
        env = dict(os.environ, GIT_CONFIG_GLOBAL="/dev/null")
        r = subprocess.run(["sh", os.path.join(self.clone, "scripts", "self-update.sh"), cmd], capture_output=True, text=True, env=env, stdin=subprocess.DEVNULL, timeout=30)
        return r.stdout

    def test_check_then_fast_forward_without_hooks(self):
        out = self.run_update("check")
        self.assertIn("behind 1", out)
        self.assertIn("log two", out)
        out = self.run_update("apply")
        self.assertTrue(out.startswith("updated "), out)
        self.assertTrue(os.path.exists(os.path.join(self.clone, "new.txt")))
        self.assertFalse(os.path.exists(self.marker), "the checkout's post-merge hook ran")

    def test_a_branch_without_upstream_follows_origin(self):
        # Switched to from FETCH_HEAD: the branch tracks nothing.
        self.git(self.work, "checkout", "-qb", "feature/x")
        with open(os.path.join(self.work, "feat.txt"), "w") as f:
            f.write("x\n")
        self.git(self.work, "add", ".")
        self.git(self.work, "commit", "-qm", "feat")
        self.git(self.work, "push", "-q", self.remote, "feature/x")
        self.git(self.clone, "fetch", "-q", "origin", "feature/x")
        self.git(self.clone, "checkout", "-qb", "feature/x", "FETCH_HEAD~1")
        out = self.run_update("check")
        self.assertIn("behind 1", out)
        self.assertIn("log feat", out)
        out = self.run_update("apply")
        self.assertTrue(out.startswith("updated "), out)
        self.assertTrue(os.path.exists(os.path.join(self.clone, "feat.txt")))

    def test_a_branch_origin_lacks_says_so(self):
        self.git(self.clone, "checkout", "-qb", "mine")
        self.assertEqual(self.run_update("check").strip(), "error no upstream branch")

    def test_a_folder_is_not_the_official_address(self):
        out = self.run_update("check")
        self.assertIn("official 0", out)
        self.assertIn("signed off", out)

    def test_an_unencrypted_address_is_refused(self):
        for url in ("http://github.com/SXMSOFTWARE/sxmshell.git", "git://github.com/SXMSOFTWARE/sxmshell.git"):
            self.git(self.clone, "remote", "set-url", "origin", url)
            out = self.run_update("check")
            self.assertTrue(out.startswith("error the update address is not encrypted"), out)
            self.assertEqual(self.run_update("apply").split(" ")[0], "error")
            self.assertFalse(os.path.exists(os.path.join(self.clone, "new.txt")))

    def test_the_official_address_and_no_token_shown(self):
        # "where" goes nowhere: these addresses are not reached here.
        script = os.path.join(self.clone, "scripts", "self-update.sh")
        for url, official in (("https://github.com/SXMSOFTWARE/sxmshell.git", "1"), ("git@github.com:SXMSOFTWARE/sxmshell", "1"),
                              ("https://github.com/someone/sxmshell.git", "0"), ("https://github.com/SXMSOFTWARE/sxmshell-evil", "0")):
            self.git(self.clone, "remote", "set-url", "origin", url)
            env = dict(os.environ, GIT_CONFIG_GLOBAL="/dev/null")
            r = subprocess.run(["sh", script, "where"], capture_output=True, text=True, env=env, timeout=30)
            self.assertIn("official " + official, r.stdout, url)
        self.git(self.clone, "remote", "set-url", "origin", "https://user:ghp_notarealtoken@github.com/SXMSOFTWARE/sxmshell.git")  # secret-scan: allow
        r = subprocess.run(["sh", script, "where"], capture_output=True, text=True, env=dict(os.environ, GIT_CONFIG_GLOBAL="/dev/null"), timeout=30)
        self.assertIn("remote https://github.com/SXMSOFTWARE/sxmshell.git", r.stdout)
        self.assertNotIn("notarealtoken", r.stdout)
        self.assertIn("official 1", r.stdout)

    @unittest.skipUnless(shutil.which("ssh-keygen"), "needs ssh-keygen")
    def test_with_allowed_signers_only_signed_commits_install(self):
        key = os.path.join(self.tmp, "key")
        subprocess.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-C", "t", "-f", key], check=True)
        with open(key + ".pub") as f:
            pub = f.read().strip()
        signers = os.path.join(self.tmp, "allowed_signers")
        with open(signers, "w") as f:
            f.write("# the maintainer\nt@t namespaces=\"git\" %s\n" % pub)
        env = dict(os.environ, GIT_CONFIG_GLOBAL="/dev/null", SXM_ALLOWED_SIGNERS=signers)
        run = lambda cmd: subprocess.run(["sh", os.path.join(self.clone, "scripts", "self-update.sh"), cmd], capture_output=True, text=True, env=env, stdin=subprocess.DEVNULL, timeout=30).stdout
        # "two" (pushed in setUp) is not signed: nothing installs.
        out = run("check")
        self.assertIn("signed none", out)
        self.assertTrue(run("apply").startswith("error an update commit is not signed"))
        self.assertFalse(os.path.exists(os.path.join(self.clone, "new.txt")))
        # A signed commit on top: still one unsigned one in the range.
        with open(os.path.join(self.work, "three.txt"), "w") as f:
            f.write("3\n")
        self.git(self.work, "add", ".")
        self.git(self.work, "-c", "gpg.format=ssh", "-c", "user.signingkey=" + key, "commit", "-S", "-qm", "three")
        self.git(self.work, "push", "-q", self.remote, "main")
        self.assertIn("signed some", run("check"))
        self.assertTrue(run("apply").startswith("error"))
        # The maintainer rewrites nothing; the user installs "two" by hand,
        # then only the signed "three" is new.
        self.git(self.clone, "merge", "-q", "--ff-only", "origin/main~1")
        out = run("check")
        self.assertIn("signed all", out)
        self.assertTrue(run("apply").startswith("updated "), out)
        self.assertTrue(os.path.exists(os.path.join(self.clone, "three.txt")))


if __name__ == "__main__":
    unittest.main()
