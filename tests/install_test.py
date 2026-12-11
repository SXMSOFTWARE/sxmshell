"""Runs scripts/install.sh --no-packages against a throwaway home folder.
Run: python3 tests/install_test.py"""

import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INSTALL = os.path.join(ROOT, "scripts", "install.sh")

# The parts of Hyprland 0.57's example hyprland.lua the installer cares about.
EXAMPLE_LUA = """local terminal = "kitty"
-- hl.on("hyprland.start", function ()
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)
hl.on("hyprland.start", function ()
  hl.exec_cmd("waybar")
  hl.exec_cmd("nm-applet")
end)
hl.config({
    input = {
        kb_layout  = "tr",
    },
})
local mainMod = "SUPER"
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })"""


class Lua(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = self.tmp.name
        self.hypr = os.path.join(self.home, ".config", "hypr")
        os.makedirs(self.hypr)
        self.lua = os.path.join(self.hypr, "hyprland.lua")
        with open(self.lua, "w") as f:
            f.write(EXAMPLE_LUA + "\n")
        # The installer refuses root and needs pacman: stand in for both.
        self.bin = os.path.join(self.home, "fakebin")
        os.makedirs(self.bin)
        for name, body in (("pacman", "exit 0"), ("id", 'echo 1000'), ("kitty", "exit 0")):
            p = os.path.join(self.bin, name)
            with open(p, "w") as f:
                f.write("#!/bin/sh\n" + body + "\n")
            os.chmod(p, 0o755)

    def tearDown(self):
        self.tmp.cleanup()

    def install(self, *args):
        env = {k: v for k, v in os.environ.items() if not k.startswith(("HYPR", "XDG_CONFIG"))}
        env.update(HOME=self.home, PATH=self.bin + ":" + os.environ["PATH"])
        p = subprocess.run(["bash", INSTALL, "--no-packages", "--yes", *args], env=env, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        self.assertNotIn("grep:", p.stderr)
        self.assertNotIn("sed:", p.stderr)
        return p.stdout + p.stderr

    def text(self):
        with open(self.lua) as f:
            return f.read()

    def test_adds_require_and_links_module_without_creating_hyprland_conf(self):
        self.install()
        self.assertFalse(os.path.exists(os.path.join(self.hypr, "hyprland.conf")))
        self.assertIn('\n-- sxmshell\nrequire("sxmshell")\n', self.text())
        link = os.path.join(self.hypr, "sxmshell.lua")
        self.assertTrue(os.path.islink(link))
        self.assertEqual(os.path.realpath(link), os.path.join(ROOT, "assets", "hyprland", "sxmshell.lua"))
        self.assertNotIn("source =", self.text())

    def test_links_the_terminal_commands(self):
        self.install()
        for name, script in (("sxm-cat", "sxm-cat.py"), ("sxm-sound-check", "sxm-sound-check.py"), ("sxmshell-doctor", "sxmshell-doctor.sh"),
                             ("sxm-cellar", "sxm-cellar.py")):
            link = os.path.join(self.home, ".local", "bin", name)
            self.assertTrue(os.path.islink(link), name)
            self.assertTrue(os.path.realpath(link).endswith(os.path.join("scripts", script)), name)

    def test_links_only(self):
        # After the shell updated itself: the commands, nothing else.
        self.install("--links")
        self.assertTrue(os.path.islink(os.path.join(self.home, ".local", "bin", "sxmshell-doctor")))
        self.assertNotIn("sxmshell", self.text())
        self.assertFalse(os.path.exists(os.path.join(self.hypr, "sxmshell.lua")))

    def test_keeps_users_media_keys(self):
        self.install()
        self.assertNotIn("sxmshell-media-keys", self.text())
        self.assertFalse(os.path.exists(os.path.join(self.hypr, "sxmshell-media-keys.lua")))

    def test_adds_media_keys_when_missing(self):
        with open(self.lua, "w") as f:
            f.write('hl.config({ input = { kb_layout = "tr" } })\n')
        self.install()
        self.assertIn('require("sxmshell-media-keys")', self.text())
        self.assertTrue(os.path.islink(os.path.join(self.hypr, "sxmshell-media-keys.lua")))

    def test_disables_other_bars_and_clashing_keys_only(self):
        out = self.install()
        t = self.text()
        self.assertIn('-- disabled by sxmshell:   hl.exec_cmd("waybar")', t)
        self.assertIn('\n  hl.exec_cmd("nm-applet")', t)
        self.assertIn('-- disabled by sxmshell: hl.bind(mainMod .. " + V",', t)
        self.assertIn('-- disabled by sxmshell: hl.bind(mainMod .. " + SHIFT + S",', t)
        self.assertIn('\nhl.bind(mainMod .. " + S",', t)
        self.assertIn('-- disabled by sxmshell: hl.bind(mainMod .. " + Q",', t)
        # Already-commented example lines stay as they were.
        self.assertIn('\n--   hl.exec_cmd("waybar & hyprpaper & firefox")', t)
        self.assertIn("disabling", out)

    def test_users_own_binds_on_shell_keys_stay(self):
        with open(self.lua, "a") as f:
            f.write('hl.bind(mainMod .. " + F", hl.dsp.exec_cmd("firefox"))\n')
            f.write('hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("thunar"))\n')
        self.install()
        t = self.text()
        self.assertIn('\nhl.bind(mainMod .. " + F", hl.dsp.exec_cmd("firefox"))', t)
        self.assertIn('\nhl.bind(mainMod .. " + T", hl.dsp.exec_cmd("thunar"))', t)

    def fake_qs(self, version_line):
        p = os.path.join(self.bin, "qs")
        with open(p, "w") as f:
            f.write("#!/bin/sh\necho '%s'\n" % version_line)
        os.chmod(p, 0o755)

    def test_old_quickshell_is_named(self):
        self.fake_qs("quickshell 0.1.0")
        self.assertIn("Quickshell 0.1.0 is too old", self.install())

    def test_new_quickshell_passes(self):
        self.fake_qs("quickshell 0.2.1, revision 1a2b3c")
        out = self.install()
        self.assertIn("Quickshell 0.2.1", out)
        self.assertNotIn("too old", out)

    def test_backs_up_before_changing(self):
        self.install()
        backups = [n for n in os.listdir(self.hypr) if n.startswith("hyprland.lua.sxmshell-backup-")]
        self.assertEqual(len(backups), 1)
        with open(os.path.join(self.hypr, backups[0])) as f:
            self.assertEqual(f.read(), EXAMPLE_LUA + "\n")

    def test_second_run_changes_nothing(self):
        self.install()
        first = self.text()
        out = self.install()
        self.assertEqual(self.text(), first)
        self.assertIn("already set up", out)

    def test_uninstall_restores_the_file(self):
        self.install()
        self.install("--uninstall")
        self.assertEqual(self.text(), EXAMPLE_LUA + "\n")
        self.assertFalse(os.path.lexists(os.path.join(self.hypr, "sxmshell.lua")))

    def test_dry_run_changes_nothing(self):
        out = self.install("--dry-run")
        self.assertEqual(self.text(), EXAMPLE_LUA + "\n")
        self.assertFalse(os.path.lexists(os.path.join(self.hypr, "sxmshell.lua")))
        self.assertIn('require("sxmshell")', out)


class Terminal(Lua):
    """The cat greets new terminals and reacts to commands; kitty takes the
    theme's colours."""

    def read(self, *parts):
        with open(os.path.join(self.home, *parts)) as f:
            return f.read()

    def test_hypridle_locks_with_sxmlock(self):
        conf = os.path.join(self.hypr, "hypridle.conf")
        with open(conf, "w") as f:
            f.write("general {\n    lock_cmd = pidof hyprlock || hyprlock\n    before_sleep_cmd = loginctl lock-session\n}\n")
        self.install()
        t = self.read(".config", "hypr", "hypridle.conf")
        self.assertIn("lock_cmd = qs -c sxmshell ipc call lock lock", t)
        self.assertNotIn("|| hyprlock\n", t)
        # Not loginctl lock-session: hypridle runs lock_cmd on logind's Lock
        # signal, which would ask logind again, forever.
        self.assertNotIn("lock_cmd = loginctl", t)
        self.assertIn("before_sleep_cmd = loginctl lock-session", t)
        self.install()
        self.assertEqual(self.read(".config", "hypr", "hypridle.conf").count("ipc call lock lock"), 1)

    def test_uninstall_gives_hypridle_back_to_hyprlock(self):
        conf = os.path.join(self.hypr, "hypridle.conf")
        original = "general {\n    lock_cmd = pidof hyprlock || hyprlock\n    before_sleep_cmd = loginctl lock-session\n}\n"
        with open(conf, "w") as f:
            f.write(original)
        self.install()
        self.install("--uninstall")
        self.assertEqual(self.read(".config", "hypr", "hypridle.conf"), original)

    def test_uninstall_removes_our_commands_only(self):
        self.install()
        bin_dir = os.path.join(self.home, ".local", "bin")
        # A command of the same name that is not ours stays.
        os.remove(os.path.join(bin_dir, "sxm-cat"))
        os.symlink("/usr/bin/true", os.path.join(bin_dir, "sxm-cat"))
        self.install("--uninstall")
        self.assertFalse(os.path.lexists(os.path.join(bin_dir, "sxmshell-doctor")))
        self.assertFalse(os.path.lexists(os.path.join(bin_dir, "sxm-sound-check")))
        self.assertFalse(os.path.lexists(os.path.join(bin_dir, "sxm-cellar")))
        self.assertTrue(os.path.islink(os.path.join(bin_dir, "sxm-cat")))

    def test_browsers_scroll_with_the_middle_button(self):
        profiles = [
            (".mozilla", "firefox", "abc.default-release"),
            (".var", "app", "app.zen_browser.zen", ".zen", "xyz.Default (release)"),
            (".zen", "q1.Default"),
        ]
        for parts in profiles:
            d = os.path.join(self.home, *parts)
            os.makedirs(d, exist_ok=True)
            with open(os.path.join(d, "prefs.js"), "w") as f:
                f.write("// prefs\n")
        # A folder without prefs.js is not a profile.
        os.makedirs(os.path.join(self.home, ".zen", "Crash Reports"), exist_ok=True)
        with open(os.path.join(self.home, *profiles[0], "user.js"), "w") as f:
            f.write('user_pref("browser.startup.page", 3);\n')
        self.install()
        self.install()
        for parts in profiles:
            t = self.read(*parts, "user.js")
            self.assertEqual(t.count('user_pref("general.autoScroll", true);'), 1, parts)
        self.assertIn("browser.startup.page", self.read(*profiles[0], "user.js"))
        self.assertFalse(os.path.exists(os.path.join(self.home, ".zen", "Crash Reports", "user.js")))
        self.install("--uninstall")
        self.assertNotIn("autoScroll", self.read(*profiles[0], "user.js"))
        self.assertIn("browser.startup.page", self.read(*profiles[0], "user.js"))
        self.assertFalse(os.path.exists(os.path.join(self.home, *profiles[1], "user.js")))

    def sddm_install(self, *args, palette=None):
        themes = os.path.join(self.home, "themes")
        confd = os.path.join(self.home, "sddm.conf.d")
        if palette:
            os.makedirs(os.path.join(self.home, ".cache", "sxmshell"), exist_ok=True)
            with open(os.path.join(self.home, ".cache", "sxmshell", "palette.json"), "w") as f:
                f.write(palette)
        env = {k: v for k, v in os.environ.items() if not k.startswith(("HYPR", "XDG_CONFIG", "XDG_CACHE"))}
        env.update(HOME=self.home, PATH=self.bin + ":" + os.environ["PATH"], SXM_FORCE_SDDM="1", SXM_SUDO="",
                   SDDM_THEMES=themes, SDDM_CONFD=confd)
        p = subprocess.run(["bash", INSTALL, "--no-packages", "--yes", *args], env=env, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        return themes, confd

    def test_sddm_gets_the_sxmshell_login_screen(self):
        themes, confd = self.sddm_install(palette='{"fg":"#ededed","dim":"#b4b1b2","accent":"#fa2e55","bg":"#161515"}')
        t = os.path.join(themes, "sxmshell")
        for f in ("Main.qml", "metadata.desktop", "theme.conf", "background.jpg"):
            self.assertTrue(os.path.exists(os.path.join(t, f)), f)
        with open(os.path.join(t, "theme.conf")) as f:
            conf = f.read()
        self.assertIn("accent=#fa2e55", conf)
        self.assertIn("bg=#161515", conf)
        with open(os.path.join(confd, "zz-sxmshell.conf")) as f:
            self.assertIn("[Theme]\nCurrent=sxmshell\n", f.read())

    def test_sddm_theme_keeps_defaults_without_a_palette(self):
        themes, _ = self.sddm_install()
        with open(os.path.join(themes, "sxmshell", "theme.conf")) as f:
            self.assertIn("accent=#e5484d", f.read())

    def maint_install(self, *args, force=True):
        lib = os.path.join(self.home, "usr-lib-sxmshell")
        actions = os.path.join(self.home, "polkit-actions")
        env = {k: v for k, v in os.environ.items() if not k.startswith(("HYPR", "XDG_CONFIG", "XDG_CACHE"))}
        env.update(HOME=self.home, PATH=self.bin + ":" + os.environ["PATH"], SXM_SUDO="",
                   SXM_MAINT_DIR=lib, SXM_POLKIT_ACTIONS=actions)
        if force:
            env["SXM_FORCE_MAINT"] = "1"
        p = subprocess.run(["bash", INSTALL, "--no-packages", "--yes", *args], env=env, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        return lib, actions, p.stdout + p.stderr

    def test_housekeeping_helper_and_its_polkit_action(self):
        lib, actions, out = self.maint_install()
        helper = os.path.join(lib, "sxm-maint")
        policy = os.path.join(actions, "org.sxmshell.maintenance.policy")
        self.assertTrue(os.access(helper, os.X_OK))
        with open(policy) as f:
            self.assertIn("<annotate key=\"org.freedesktop.policykit.exec.path\">/usr/lib/sxmshell/sxm-maint</annotate>", f.read())
        self.assertIn("Housekeeping helper", out)
        # Same files: the second run leaves them alone.
        _, _, out = self.maint_install()
        self.assertNotIn("Housekeeping helper", out)
        self.maint_install("--uninstall")
        self.assertFalse(os.path.exists(helper))
        self.assertFalse(os.path.exists(policy))

    def test_no_packages_skips_the_root_helper(self):
        lib, actions, _ = self.maint_install(force=False)
        self.assertFalse(os.path.exists(lib))
        self.assertFalse(os.path.exists(actions))

    def test_no_hypridle_conf_is_left_alone(self):
        self.install()
        self.assertFalse(os.path.exists(os.path.join(self.hypr, "hypridle.conf")))

    def test_fish_gets_a_conf_d_snippet(self):
        self.install()
        t = self.read(".config", "fish", "conf.d", "sxmshell.fish")
        self.assertIn("sxm-cat --greet --live", t)
        self.assertIn("--hook fish | source", t)
        self.assertIn("status is-interactive", t)
        self.assertIn("set -g fish_greeting", t)

    def test_existing_bashrc_and_zshrc_get_a_block_once(self):
        for rc in (".bashrc", ".zshrc"):
            with open(os.path.join(self.home, rc), "w") as f:
                f.write("alias ll='ls -l'\n")
        self.install()
        self.install()
        b = self.read(".bashrc")
        self.assertEqual(b.count("# >>> sxmshell >>>"), 1)
        self.assertIn('--hook bash', b)
        self.assertIn("--greet", b)
        self.assertIn("alias ll='ls -l'", b)
        self.assertIn("--hook zsh", self.read(".zshrc"))

    def test_missing_bashrc_is_not_created(self):
        self.install()
        self.assertFalse(os.path.exists(os.path.join(self.home, ".bashrc")))
        self.assertFalse(os.path.exists(os.path.join(self.home, ".zshrc")))

    def test_kitty_includes_the_theme_file(self):
        os.makedirs(os.path.join(self.home, ".config", "kitty"))
        with open(os.path.join(self.home, ".config", "kitty", "kitty.conf"), "w") as f:
            f.write("font_size 12\n")
        self.install()
        self.install()
        k = self.read(".config", "kitty", "kitty.conf")
        self.assertEqual(k.count("include sxmshell-theme.conf"), 1)
        self.assertTrue(k.startswith("font_size 12\n"))

    def test_kitty_conf_is_created_when_missing(self):
        self.install()
        self.assertIn("include sxmshell-theme.conf", self.read(".config", "kitty", "kitty.conf"))

    def fake_fish(self):
        p = os.path.join(self.bin, "fish")
        with open(p, "w") as f:
            f.write("#!/bin/sh\nexit 0\n")
        os.chmod(p, 0o755)
        return p

    def test_kitty_opens_fish_when_installed(self):
        fish = self.fake_fish()
        self.install()
        self.install()
        k = self.read(".config", "kitty", "kitty.conf")
        self.assertEqual(k.count("shell " + fish + "\n"), 1)

    def test_kitty_shell_line_of_the_user_is_kept(self):
        self.fake_fish()
        os.makedirs(os.path.join(self.home, ".config", "kitty"))
        with open(os.path.join(self.home, ".config", "kitty", "kitty.conf"), "w") as f:
            f.write("shell /bin/zsh\n")
        self.install()
        k = self.read(".config", "kitty", "kitty.conf")
        self.assertEqual([l for l in k.splitlines() if l.startswith("shell ")], ["shell /bin/zsh"])

    def test_uninstall_removes_the_gtk_import(self):
        gtk = os.path.join(self.home, ".config", "gtk-3.0")
        os.makedirs(gtk)
        with open(os.path.join(gtk, "gtk.css"), "w") as f:
            f.write('@import url("sxmshell-colors.css");\nbutton { padding: 2px; }\n')
        with open(os.path.join(gtk, "sxmshell-colors.css"), "w") as f:
            f.write("/* colours */\n")
        self.install()
        self.install("--uninstall")
        self.assertEqual(self.read(".config", "gtk-3.0", "gtk.css"), "button { padding: 2px; }\n")
        self.assertFalse(os.path.exists(os.path.join(gtk, "sxmshell-colors.css")))

    def test_uninstall_removes_the_kitty_shell_line(self):
        fish = self.fake_fish()
        self.install()
        self.install("--uninstall")
        self.assertNotIn("shell " + fish, self.read(".config", "kitty", "kitty.conf"))

    def test_uninstall_removes_terminal_setup(self):
        with open(os.path.join(self.home, ".bashrc"), "w") as f:
            f.write("alias ll='ls -l'\n")
        self.install()
        self.install("--uninstall")
        self.assertEqual(self.read(".bashrc"), "alias ll='ls -l'\n")
        self.assertFalse(os.path.exists(os.path.join(self.home, ".config", "fish", "conf.d", "sxmshell.fish")))
        self.assertNotIn("sxmshell-theme.conf", self.read(".config", "kitty", "kitty.conf"))


class Conf(unittest.TestCase):
    """The classic hyprland.conf path keeps working."""

    def test_conf_gets_source_line(self):
        with tempfile.TemporaryDirectory() as home:
            hypr = os.path.join(home, ".config", "hypr")
            os.makedirs(hypr)
            conf = os.path.join(hypr, "hyprland.conf")
            with open(conf, "w") as f:
                f.write("exec-once = waybar\nbind = $mainMod, Q, exec, $terminal\nbind = $mainMod, C, killactive,\nbind = $mainMod, V, togglefloating,\nbind = $mainMod SHIFT, S, movetoworkspace, special:magic\nbind = $mainMod, S, togglespecialworkspace, magic\nbind = $mainMod, 1, workspace, 1\nbind = $mainMod SHIFT, 0, movetoworkspace, 10\nbind = $mainMod, mouse_down, workspace, e+1\n")
            fb = os.path.join(home, "fakebin")
            os.makedirs(fb)
            for name, body in (("pacman", "exit 0"), ("id", "echo 1000")):
                with open(os.path.join(fb, name), "w") as f:
                    f.write("#!/bin/sh\n" + body + "\n")
                os.chmod(os.path.join(fb, name), 0o755)
            env = {k: v for k, v in os.environ.items() if not k.startswith(("HYPR", "XDG_CONFIG"))}
            env.update(HOME=home, PATH=fb + ":" + os.environ["PATH"])
            p = subprocess.run(["bash", INSTALL, "--no-packages", "--yes"], env=env, capture_output=True, text=True)
            self.assertEqual(p.returncode, 0, p.stderr)
            with open(conf) as f:
                t = f.read()
            self.assertIn("source = " + home + "/.config/quickshell/sxmshell/assets/hyprland/sxmshell.conf", t)
            self.assertIn("# disabled by sxmshell: exec-once = waybar", t)
            self.assertIn("# disabled by sxmshell: bind = $mainMod, Q, exec, $terminal", t)
            self.assertIn("# disabled by sxmshell: bind = $mainMod, V, togglefloating,", t)
            self.assertIn("# disabled by sxmshell: bind = $mainMod SHIFT, S, movetoworkspace", t)
            self.assertIn("\nbind = $mainMod, C, killactive,", t)
            # Workspace keys: ours go to empty ones too, on this monitor.
            self.assertIn("# disabled by sxmshell: bind = $mainMod, 1, workspace, 1", t)
            self.assertIn("# disabled by sxmshell: bind = $mainMod SHIFT, 0, movetoworkspace, 10", t)
            self.assertIn("# disabled by sxmshell: bind = $mainMod, mouse_down, workspace, e+1", t)
            self.assertIn("\nbind = $mainMod, S, togglespecialworkspace", t)
            self.assertFalse(os.path.exists(os.path.join(hypr, "hyprland.lua")))


    def test_users_own_binds_stay_and_are_named(self):
        with tempfile.TemporaryDirectory() as home:
            hypr = os.path.join(home, ".config", "hypr")
            os.makedirs(hypr)
            conf = os.path.join(hypr, "hyprland.conf")
            mine = "bind = $mainMod, Q, exec, firefox\nbind = $mainMod, F, fullscreen, 0\nbind = SUPER, RETURN, exec, alacritty\n"
            with open(conf, "w") as f:
                f.write("bind = $mainMod, V, togglefloating,\n" + mine)
            fb = os.path.join(home, "fakebin")
            os.makedirs(fb)
            for name, body in (("pacman", "exit 0"), ("id", "echo 1000")):
                with open(os.path.join(fb, name), "w") as f:
                    f.write("#!/bin/sh\n" + body + "\n")
                os.chmod(os.path.join(fb, name), 0o755)
            env = {k: v for k, v in os.environ.items() if not k.startswith(("HYPR", "XDG_CONFIG"))}
            env.update(HOME=home, PATH=fb + ":" + os.environ["PATH"])
            p = subprocess.run(["bash", INSTALL, "--no-packages", "--yes"], env=env, capture_output=True, text=True)
            self.assertEqual(p.returncode, 0, p.stderr)
            with open(conf) as f:
                t = f.read()
            self.assertIn("# disabled by sxmshell: bind = $mainMod, V, togglefloating,", t)
            for line in mine.splitlines():
                self.assertIn("\n" + line + "\n", t)
                self.assertIn(line, p.stderr)
            self.assertNotIn("togglefloating", p.stderr)


class Update(unittest.TestCase):
    """--update in a checkout whose branch came from FETCH_HEAD (no upstream)."""

    def git(self, cwd, *args):
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        return subprocess.run(["git", "-c", "init.defaultBranch=main", "-c", "advice.detachedHead=false", *args],
                              cwd=cwd, env=env, check=True, capture_output=True, text=True).stdout.strip()

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        t = self.tmp.name
        self.home = os.path.join(t, "home")
        os.makedirs(self.home)
        # The installer refuses root and needs pacman: stand in for both.
        self.bin = os.path.join(t, "fakebin")
        os.makedirs(self.bin)
        for name, body in (("pacman", "exit 0"), ("id", "echo 1000")):
            with open(os.path.join(self.bin, name), "w") as f:
                f.write("#!/bin/sh\n" + body + "\n")
            os.chmod(os.path.join(self.bin, name), 0o755)
        src = self.src = os.path.join(t, "src")
        os.makedirs(os.path.join(src, "scripts"))
        with open(INSTALL) as f, open(os.path.join(src, "scripts", "install.sh"), "w") as g:
            g.write(f.read())
        self.git(t, "init", "-q", src)
        self.git(src, "add", "-A")
        self.git(src, "commit", "-qm", "one")
        self.git(src, "switch", "-qc", "feature/x")
        self.git(src, "commit", "-q", "--allow-empty", "-m", "two")
        self.git(src, "switch", "-q", "main")
        self.git(t, "clone", "-q", "--bare", src, os.path.join(t, "origin.git"))
        self.git(src, "remote", "add", "origin", os.path.join(t, "origin.git"))
        self.work = os.path.join(t, "work")
        self.git(t, "clone", "-q", os.path.join(t, "origin.git"), self.work)
        # As in the instructions: fetch the branch and switch to FETCH_HEAD.
        self.git(self.work, "fetch", "-q", "origin", "feature/x")
        self.git(self.work, "switch", "-qC", "feature/x", "FETCH_HEAD")

    def tearDown(self):
        self.tmp.cleanup()

    def update(self):
        env = {k: v for k, v in os.environ.items() if not k.startswith(("HYPR", "XDG_CONFIG"))}
        env.update(HOME=self.home, PATH=self.bin + ":" + os.environ["PATH"])
        p = subprocess.run(["bash", os.path.join(self.work, "scripts", "install.sh"), "--update", "--no-packages", "--yes"],
                           env=env, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        return p.stdout + p.stderr

    def test_sets_the_upstream_and_pulls(self):
        self.assertNotEqual(subprocess.run(["git", "-C", self.work, "rev-parse", "@{u}"], capture_output=True).returncode, 0)
        self.git(self.src, "switch", "-q", "feature/x")
        self.git(self.src, "commit", "-q", "--allow-empty", "-m", "three")
        self.git(self.src, "push", "-q", "origin", "feature/x")
        self.update()
        self.assertEqual(self.git(self.work, "rev-parse", "--abbrev-ref", "@{u}"), "origin/feature/x")
        self.assertEqual(self.git(self.work, "log", "-1", "--format=%s"), "three")
        self.assertTrue(os.path.islink(os.path.join(self.home, ".local", "bin", "sxm-cellar")))

    def test_a_branch_origin_lacks_is_left_alone(self):
        self.git(self.work, "switch", "-qc", "local-only")
        out = self.update()
        self.assertIn("local-only has no branch on origin", out)
        self.assertTrue(os.path.islink(os.path.join(self.home, ".local", "bin", "sxm-cat")))


if __name__ == "__main__":
    unittest.main()
