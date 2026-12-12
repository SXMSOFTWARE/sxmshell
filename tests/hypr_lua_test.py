"""Loads assets/hyprland/sxmshell.lua in a stand-in for Hyprland's Lua API
and checks what it asks Hyprland to do. Skipped when no Lua is installed,
unless SXM_REQUIRE_LUA=1 (CI), where a missing Lua fails.
Run: python3 tests/hypr_lua_test.py"""

import json
import os
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets", "hyprland")
LUA = next((shutil.which(n) for n in ("lua5.4", "lua", "luajit", "lua5.3") if shutil.which(n)), None)

# A fake `hl` that records every call. OPTIONS can switch parts off to act
# like a Hyprland that lacks them or rejects their arguments.
HARNESS = r"""
local opts = OPTIONS
local log = { binds = {}, unbinds = {}, layer_rules = {}, on = {}, exec = {}, started = {}, configs = {}, gestures = {}, window_rules = {} }
local function act(kind, arg) return { kind = kind, arg = arg } end
hl = {
  dsp = {
    exec_cmd = function(c) return act("exec", c) end,
    window = {
      close = function() return act("window.close") end,
      float = function(a) return act("window.float", a) end,
      move = function(a) return act("window.move", a) end,
    },
    focus = function(a) return act("focus", a) end,
  },
  unbind = function(keys) log.unbinds[#log.unbinds + 1] = keys end,
  get_config = function(k) if k == "input:kb_options" then return KB_OPTIONS end return nil end,
  bind = function(keys, action, flags)
    log.binds[#log.binds + 1] = { keys = keys, action = action, flags = flags or {} }
  end,
  layer_rule = function(r)
    if opts.layer_rule_fails then error("unknown field") end
    log.layer_rules[#log.layer_rules + 1] = r
  end,
  on = function(ev, fn) log.on[#log.on + 1] = ev; if ev == "hyprland.start" then fn() end end,
  exec_cmd = function(c) log.exec[#log.exec + 1] = c end,
  config = function(t) log.configs[#log.configs + 1] = t end,
}
if not opts.no_fullscreen then hl.dsp.window.fullscreen = function(a) return act("window.fullscreen", a) end end
hl.window_rule = function(r) log.window_rules[#log.window_rules + 1] = r end
if opts.gestures then hl.gesture = function(g) log.gestures[#log.gestures + 1] = g end end
if opts.global then hl.dsp.global = function(name) return act("global", name) end end
if opts.global_fails then hl.dsp.global = function() error("bad args") end end
package.path = DIR .. "/?.lua;" .. EXTRA .. "/?.lua;" .. package.path
for _, m in ipairs(MODULES) do require(m) end
local function enc(v)
  local t = type(v)
  if t == "table" then
    local n, parts = #v, {}
    if n > 0 then for i = 1, n do parts[#parts+1] = enc(v[i]) end return "[" .. table.concat(parts, ",") .. "]" end
    for k, x in pairs(v) do parts[#parts+1] = string.format("%q", tostring(k)) .. ":" .. enc(x) end
    return "{" .. table.concat(parts, ",") .. "}"
  elseif t == "string" then return string.format("%q", v):gsub("\\\n", "\\n")
  elseif t == "boolean" or t == "number" then return tostring(v) end
  return "null"
end
print(enc(log))
"""


def run(modules=("sxmshell",), files=None, kb_options="", **opts):
    with tempfile.TemporaryDirectory() as d:
        for name, text in (files or {}).items():
            with open(os.path.join(d, name), "w") as f:
                f.write(text)
        script = os.path.join(d, "h.lua")
        lua_opts = "{" + ",".join(f"{k}=true" for k, v in opts.items() if v) + "}"
        mods = "{" + ",".join(f'"{m}"' for m in modules) + "}"
        with open(script, "w") as f:
            f.write(f"KB_OPTIONS={json.dumps(kb_options)}\nOPTIONS={lua_opts}\nDIR={json.dumps(ASSETS)}\nEXTRA={json.dumps(d)}\nMODULES={mods}\n" + HARNESS)
        p = subprocess.run([LUA, script], capture_output=True, text=True)
        if p.returncode != 0:
            raise AssertionError(p.stderr)
        return json.loads(p.stdout.strip().splitlines()[-1])


def keys(log):
    return {b["keys"]: b for b in log["binds"]}


if LUA is None and os.environ.get("SXM_REQUIRE_LUA") == "1":
    raise SystemExit("hypr_lua_test: no Lua interpreter (lua5.4, lua, luajit) and SXM_REQUIRE_LUA=1")


@unittest.skipIf(LUA is None, "no Lua interpreter")
class Integration(unittest.TestCase):
    def test_starts_shell_and_clipboard_watchers(self):
        log = run(global_=False)
        self.assertIn("hyprland.start", log["on"])
        # Through the start script: flatpak apps and the icon theme.
        self.assertIn("~/.config/quickshell/sxmshell/scripts/start.sh", log["exec"])
        self.assertIn("wl-paste --type text --watch cliphist store", log["exec"])
        self.assertIn("wl-paste --type image --watch cliphist store", log["exec"])

    def test_uses_global_shortcuts_when_hyprland_has_them(self):
        b = keys(run(**{"global": True}))
        self.assertEqual(b["SUPER + SPACE"]["action"], {"kind": "global", "arg": "sxmshell:launcher"})
        self.assertEqual(b["SUPER + L"]["action"], {"kind": "global", "arg": "sxmshell:lock"})
        self.assertEqual(b["Print"]["action"], {"kind": "global", "arg": "sxmshell:screenshot"})
        self.assertEqual(b["SHIFT + Print"]["action"], {"kind": "global", "arg": "sxmshell:screenshot-screen"})
        self.assertEqual(len(b), 60)
        self.assertEqual(b["SUPER + N"]["action"], {"kind": "global", "arg": "sxmshell:workspace-new"})
        self.assertEqual(b["CTRL + SHIFT + ESCAPE"]["action"], {"kind": "global", "arg": "sxmshell:processes"})

    def test_falls_back_to_ipc_without_global(self):
        b = keys(run())
        self.assertEqual(b["SUPER + SPACE"]["action"], {"kind": "exec", "arg": "qs -c sxmshell ipc call launcher toggle"})
        self.assertEqual(b["SUPER + SHIFT + N"]["action"], {"kind": "exec", "arg": "qs -c sxmshell ipc call notifications toggleDnd"})
        self.assertEqual(b["SHIFT + Print"]["action"], {"kind": "exec", "arg": "qs -c sxmshell ipc call screenshot capture screen"})
        self.assertEqual(b["SUPER + L"]["action"], {"kind": "exec", "arg": "qs -c sxmshell ipc call lock lock"})
        self.assertEqual(b["CTRL + SHIFT + ESCAPE"]["action"], {"kind": "exec", "arg": "qs -c sxmshell ipc call controlcenter page processes"})
        self.assertEqual(len(b), 60)

    def test_falls_back_to_ipc_when_global_rejects_arguments(self):
        b = keys(run(global_fails=True))
        self.assertEqual(b["SUPER + A"]["action"], {"kind": "exec", "arg": "qs -c sxmshell ipc call controlcenter toggle"})

    def test_blur_and_no_animation_layer_rules(self):
        rules = run()["layer_rules"]
        blur = [r for r in rules if r.get("blur")]
        self.assertEqual(len(blur), 1)
        self.assertEqual(blur[0]["match"], {"namespace": "^sxmshell-.*$"})
        self.assertEqual(blur[0]["ignore_alpha"], 0.3)
        noanim = {r["match"]["namespace"] for r in rules if r.get("no_anim")}
        self.assertIn("^sxmshell-launcher$", noanim)
        self.assertIn("^sxmshell-overview$", noanim)
        self.assertEqual(len(noanim), 19)

    def test_wine_windows_skip_animations_shadow_and_blur(self):
        rules = [r for r in run()["window_rules"] if r.get("name") == "sxmshell-wine"]
        self.assertEqual(len(rules), 1)
        r = rules[0]
        self.assertEqual(r["match"], {"class": "^(.*\\.[Ee][Xx][Ee])$"})
        self.assertTrue(r["no_anim"] and r["no_blur"] and r["no_shadow"])
        self.assertFalse(r.get("float"))

    def test_fl_studio_told_fullscreen_but_stays_tiled(self):
        rules = [r for r in run()["window_rules"] if r.get("name") == "sxmshell-fl-studio"]
        self.assertEqual(len(rules), 1)
        r = rules[0]
        self.assertEqual(r["match"], {"class": "^([Ff][Ll](64)?\\.[Ee][Xx][Ee])$", "title": "^(.*FL Studio.*)$"})
        self.assertEqual(r["fullscreen_state"], "0 2")
        self.assertFalse(r.get("float") or r.get("fullscreen"))

    def test_fl_studio_blank_panels_open_hidden(self):
        rules = [r for r in run()["window_rules"] if r.get("name") == "sxmshell-fl-studio-blank"]
        self.assertEqual(len(rules), 1)
        r = rules[0]
        self.assertEqual(r["match"], {"class": "^([Ff][Ll](64)?\\.[Ee][Xx][Ee])$", "title": "^$"})
        # The same hidden workspace SxMcellar's watcher uses.
        self.assertEqual(r["workspace"], "special:sxmcellar silent")
        with open(os.path.join(ROOT, "assets", "hyprland", "sxmshell.conf")) as f:
            self.assertIn("windowrulev2 = workspace special:sxmcellar silent, class:^([Ff][Ll](64)?\\.[Ee][Xx][Ee])$, "
                          "title:^$", f.read())

    def test_rejected_layer_rules_do_not_stop_the_rest(self):
        log = run(layer_rule_fails=True)
        self.assertEqual(len(keys(log)), 60)
        self.assertIn("~/.config/quickshell/sxmshell/scripts/start.sh", log["exec"])
        warn = [c for c in log["exec"] if "notify-send" in c]
        self.assertEqual(len(warn), 1)
        self.assertIn("layer", warn[0])

    def test_no_warning_when_everything_worked(self):
        self.assertFalse([c for c in run()["exec"] if "notify-send" in c])

    def test_window_keys(self):
        b = keys(run(**{"global": True}))
        self.assertEqual(b["SUPER + Q"]["action"], {"kind": "window.close"})
        self.assertEqual(b["SUPER + O"]["action"], {"kind": "global", "arg": "sxmshell:overview"})
        self.assertEqual(b["SUPER + RETURN"]["action"], {"kind": "exec", "arg": "kitty"})
        # Super+F fits the window to the screen (bar and gaps stay),
        # Ctrl+Super+F is real fullscreen.
        self.assertEqual(b["SUPER + F"]["action"], {"kind": "window.fullscreen", "arg": {"mode": "maximized"}})
        self.assertEqual(b["SUPER + CTRL + F"]["action"], {"kind": "window.fullscreen", "arg": {"mode": "fullscreen"}})
        self.assertEqual(b["SUPER + T"]["action"], {"kind": "window.float", "arg": {"action": "toggle"}})

    def test_a_missing_window_action_skips_only_that_key(self):
        log = run(no_fullscreen=True)
        b = keys(log)
        self.assertNotIn("SUPER + F", b)
        self.assertNotIn("SUPER + CTRL + F", b)
        self.assertIn("SUPER + Q", b)
        warn = [c for c in log["exec"] if "notify-send" in c]
        self.assertEqual(len(warn), 1)
        self.assertIn("SUPER + F", warn[0])

    def test_super_m_moves_the_window_to_the_other_monitor(self):
        log = run()
        self.assertEqual(keys(log)["SUPER + M"]["action"], {"kind": "window.move", "arg": {"monitor": "+1"}})
        # The example config's SUPER+M ends the session: our keys replace
        # whatever was bound on them before.
        self.assertIn("SUPER + M", log["unbinds"])
        self.assertIn("SUPER + L", log["unbinds"])

    def test_letting_go_of_alt_finishes_the_switcher(self):
        b = keys(run(**{"global": True}))
        self.assertEqual(b["ALT + TAB"]["action"], {"kind": "global", "arg": "sxmshell:switcher"})
        self.assertEqual(b["ALT + ALT_L"]["action"], {"kind": "global", "arg": "sxmshell:switcher-commit"})
        self.assertTrue(b["ALT + ALT_L"]["flags"].get("release"))
        # Turned off in Settings: no release key either.
        off = keys(run(files={"sxmshell-binds.lua": 'return { keys = { ["switcher"] = "" } }'}))
        self.assertNotIn("ALT + TAB", off)
        self.assertNotIn("ALT + ALT_L", off)

    def test_extras_gestures_rules_and_zoom(self):
        extras = """return {
            gestures = { { fingers = 3, direction = "horizontal", action = "workspace" }, { fingers = 4, direction = "up", action = "overview" } },
            rules = { { class = "^(firefox)$", workspace = 2, silent = true, float = false, pin = false, opacity = 0.9 } },
            zoom = 2,
        }"""
        log = run(files={"sxmshell-extras.lua": extras}, gestures=True, **{"global": True})
        self.assertIn({"cursor": {"zoom_factor": 2}}, log["configs"])
        self.assertEqual(len(log["gestures"]), 2)
        self.assertEqual(log["gestures"][0]["action"], "workspace")
        self.assertEqual(log["gestures"][1]["action"], {"kind": "global", "arg": "sxmshell:overview"})
        self.assertEqual(log["window_rules"][0]["match"], {"class": "^(firefox)$"})
        self.assertEqual(log["window_rules"][0]["workspace"], "2 silent")
        self.assertEqual(log["window_rules"][0]["opacity"], "0.9")
        self.assertFalse([c for c in log["exec"] if "notify-send" in c])

    def test_extras_on_a_hyprland_without_gestures_warn_once(self):
        extras = 'return { gestures = { { fingers = 3, direction = "horizontal", action = "workspace" } }, rules = {}, zoom = 1 }'
        log = run(files={"sxmshell-extras.lua": extras})
        warn = [c for c in log["exec"] if "notify-send" in c]
        self.assertEqual(len(warn), 1)
        self.assertIn("gesture", warn[0])
        self.assertEqual(len(keys(log)), 60)

    def test_defaults_match_the_settings_page(self):
        import re
        with open(os.path.join(ROOT, "core", "Keybinds.js")) as f:
            js = f.read()
        want = set(re.findall(r'\{ id: "[^"]+", keys: "([^"]+)"', js))
        got = {k for k in keys(run()) if not re.match(r"SUPER \+ (SHIFT \+ |CTRL \+ )?([0-9]|mouse_(up|down)|LEFT|RIGHT)$", k) and k != "ALT + ALT_L"}
        self.assertEqual(got, want)

    def test_workspace_keys_go_anywhere_even_empty(self):
        log = run()
        b = keys(log)
        # Super+1..9, 0 = 10: that workspace on this monitor, empty or not
        # (not jumping to the monitor where it happens to be open).
        self.assertEqual(b["SUPER + 1"]["action"], {"kind": "focus", "arg": {"workspace": 1, "on_current_monitor": True}})
        self.assertEqual(b["SUPER + 0"]["action"], {"kind": "focus", "arg": {"workspace": 10, "on_current_monitor": True}})
        self.assertEqual(b["SUPER + SHIFT + 3"]["action"], {"kind": "window.move", "arg": {"workspace": 3}})
        # Next / previous count empty workspaces too: going on past the last
        # one opens a new one (r+1, not e+1 which skips to the next in use).
        for k in ("SUPER + CTRL + RIGHT", "SUPER + mouse_down"):
            self.assertEqual(b[k]["action"], {"kind": "focus", "arg": {"workspace": "r+1"}}, k)
        for k in ("SUPER + CTRL + LEFT", "SUPER + mouse_up"):
            self.assertEqual(b[k]["action"], {"kind": "focus", "arg": {"workspace": "r-1"}}, k)
        # They replace the example config's binds on the same keys.
        self.assertIn("SUPER + mouse_down", log["unbinds"])
        self.assertIn("SUPER + 1", log["unbinds"])

    def test_workspace_keys_can_be_left_to_the_config(self):
        log = run(files={"sxmshell-binds.lua": "return { keys = {}, extra = {}, workspace_keys = false }\n"})
        self.assertNotIn("SUPER + 1", keys(log))
        self.assertNotIn("SUPER + mouse_down", keys(log))

    def test_keys_changed_in_settings(self):
        data = ('return { keys = { ["launcher"] = "SUPER + D", ["power"] = "" },\n'
                '  extra = { { keys = "SUPER + B", action = "exec", arg = "zen-browser" },\n'
                '            { keys = "SUPER + 1", action = "workspace", arg = "1" },\n'
                '            { keys = "SUPER + SHIFT + 1", action = "move-to-workspace", arg = "1" },\n'
                '            { keys = "SUPER + X", action = "os.exit", arg = "" } },\n'
                '  altgr_right_ctrl = true }\n')
        log = run(files={"sxmshell-binds.lua": data}, kb_options="grp:alt_shift_toggle")
        b = keys(log)
        self.assertEqual(b["SUPER + D"]["action"], {"kind": "exec", "arg": "qs -c sxmshell ipc call launcher toggle"})
        self.assertNotIn("SUPER + SPACE", b)
        self.assertNotIn("SUPER + ESCAPE", b)
        self.assertEqual(b["SUPER + B"]["action"], {"kind": "exec", "arg": "zen-browser"})
        self.assertEqual(b["SUPER + 1"]["action"], {"kind": "focus", "arg": {"workspace": 1, "on_current_monitor": True}})
        self.assertEqual(b["SUPER + SHIFT + 1"]["action"], {"kind": "window.move", "arg": {"workspace": 1, "follow": False}})
        self.assertNotIn("SUPER + X", b)
        # Right Ctrl types what AltGr types (@ with Right Ctrl + Q), on top
        # of the options already set.
        self.assertIn({"input": {"kb_options": "grp:alt_shift_toggle,lv3:switch"}}, log["configs"])

    def test_right_ctrl_option_is_not_added_twice(self):
        data = 'return { keys = {}, extra = {}, altgr_right_ctrl = true }\n'
        log = run(files={"sxmshell-binds.lua": data}, kb_options="lv3:switch")
        self.assertFalse([c for c in log["configs"] if "input" in c])

    def test_broken_binds_file_keeps_the_defaults(self):
        log = run(files={"sxmshell-binds.lua": "return {"})
        self.assertIn("SUPER + SPACE", keys(log))
        warn = [c for c in log["exec"] if "notify-send" in c]
        self.assertEqual(len(warn), 1)
        self.assertIn("shortcuts", warn[0])

    def test_hides_hyprlands_own_wallpaper_and_logo(self):
        misc = [c["misc"] for c in run()["configs"] if "misc" in c]
        self.assertEqual(misc, [{"disable_hyprland_logo": True, "force_default_wallpaper": 0}])

    def test_loads_the_theme_the_shell_wrote(self):
        theme = 'hl.config({ general = { col = { inactive_border = "rgba(3a2a2eaa)" } } })\n'
        log = run(files={"sxmshell-theme.lua": theme})
        self.assertIn({"general": {"col": {"inactive_border": "rgba(3a2a2eaa)"}}}, log["configs"])
        self.assertFalse([c for c in log["exec"] if "notify-send" in c])

    def test_loads_the_displays_file(self):
        mon = 'hl.config({ monitors_from_shell = true })\n'
        log = run(files={"sxmshell-monitors.lua": mon})
        self.assertIn({"monitors_from_shell": True}, log["configs"])

    def test_no_theme_file_yet_is_not_a_problem(self):
        self.assertFalse([c for c in run()["exec"] if "notify-send" in c])

    def test_broken_theme_file_is_reported(self):
        log = run(files={"sxmshell-theme.lua": "hl.config({ \n"})
        warn = [c for c in log["exec"] if "notify-send" in c]
        self.assertEqual(len(warn), 1)
        self.assertIn("theme", warn[0])

    def test_media_keys(self):
        b = keys(run(modules=("sxmshell-media-keys",)))
        self.assertEqual(b["XF86AudioRaiseVolume"]["action"]["arg"], "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+")
        self.assertEqual(b["XF86AudioRaiseVolume"]["flags"], {"locked": True, "repeating": True})
        self.assertEqual(b["XF86AudioMute"]["flags"], {"locked": True})
        self.assertEqual(len(b), 9)


if __name__ == "__main__":
    unittest.main()
