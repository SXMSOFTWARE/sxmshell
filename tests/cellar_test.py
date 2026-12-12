"""scripts/sxm-cellar.py: registry hives, .reg files, shortcuts, paths and
cellars, without Wine (a fake one stands in where a command would run it).
Run: python3 tests/cellar_test.py
With SXM_WINE_TESTS=1 and Wine installed, a real prefix is made too (slow)."""

import importlib.util
import json
import os
import shutil
import signal
import struct
import subprocess
import sys
import tempfile
import time
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPT = os.path.join(ROOT, "scripts", "sxm-cellar.py")
spec = importlib.util.spec_from_file_location("sxmcellar", SCRIPT)
cel = importlib.util.module_from_spec(spec)
sys.modules["sxmcellar"] = cel  # parsed hives are cached with pickle
spec.loader.exec_module(cel)

HIVE = r'''WINE REGISTRY Version 2
;; All keys relative to \\User\\S-1-5-21

#arch=win64

[Software\\Image-Line\\FL Studio 21] 1797000000
#time=1db0000000000
@="default"
"Plain"="a \"quoted\" \\ path"
"T\xfcrk\x00e7e \x15f"="\x011f\x0131\x15f"
"Exp"=str(2):"%USERPROFILE%\\x"
"Multi"=str(7):"one\0two words\0"
"Num"=dword:0000002a
"Bin"=hex:de,ad,be,ef
"Q"=hex(b):35,1c,dc,df,02,00,00,00
"Long"=hex:00,01,02,03,04,05,06,07,08,09,0a,0b,0c,0d,0e,0f,10,11,12,13,14,15,\
  16,17,18,19

[Software\\Wine\\DllOverrides] 1797000000
"winemenubuilder.exe"=""
"d3d11"="native,builtin"

[Control Panel\\Desktop] 1797000000
"LogPixels"=dword:00000078
'''


class Escapes(unittest.TestCase):
    def test_wine_unescape(self):
        self.assertEqual(cel.wine_unescape(r"a\x15f b"), "a\u015f b")
        # Wine pads to four digits when a hex digit follows.
        self.assertEqual(cel.wine_unescape(r"a\x015fb"), "a\u015fb")
        self.assertEqual(cel.wine_unescape(r"tab\there"), "tab\there")
        self.assertEqual(cel.wine_unescape(r"\033x"), "\x1bx")
        self.assertEqual(cel.wine_unescape(r"\\ \""), "\\ \"")
        self.assertEqual(cel.wine_unescape("plain"), "plain")


class Hives(unittest.TestCase):
    def setUp(self):
        self.h = cel.parse_hive(HIVE)

    def test_values_of_every_type(self):
        k = "Software\\Image-Line\\FL Studio 21"
        self.assertEqual(self.h.value(k, ""), "default")
        self.assertEqual(self.h.value(k, "plain"), 'a "quoted" \\ path')
        self.assertEqual(self.h.value(k, "Türkçe ş"), "ğış")
        self.assertEqual(self.h.value(k, "Exp"), "%USERPROFILE%\\x")
        self.assertEqual(self.h.value(k, "Multi"), ["one", "two words"])
        self.assertEqual(self.h.value(k, "Num"), 42)
        self.assertEqual(self.h.value(k, "Bin"), "de ad be ef")
        self.assertEqual(self.h.value(k, "Q"), 12345678901)
        self.assertEqual(self.h.value(k, "Long"), " ".join("%02x" % i for i in range(26)))

    def test_parents_and_children(self):
        self.assertEqual(self.h.subkeys(""), ["Control Panel", "Software"])
        self.assertEqual(self.h.subkeys("software"), ["Image-Line", "Wine"])
        self.assertIsNotNone(self.h.get("SOFTWARE\\IMAGE-LINE"))

    def test_split_key_aliases(self):
        self.assertEqual(cel.split_key("HKCU\\Software\\X"), ("HKEY_CURRENT_USER", "Software\\X"))
        self.assertEqual(cel.split_key("hklm"), ("HKEY_LOCAL_MACHINE", ""))
        self.assertEqual(cel.canon_key("HKCR\\.txt"), "HKEY_CLASSES_ROOT\\.txt")
        self.assertEqual(cel.hive_path("/p", "HKEY_CLASSES_ROOT", ".txt"), ("/p/system.reg", "Software\\Classes\\.txt"))
        with self.assertRaises(cel.Fail):
            cel.split_key("HKEY_NOPE\\x")


class RegFiles(unittest.TestCase):
    ENTRIES = [
        {"key": "HKEY_CURRENT_USER\\Software\\Test", "values": [
            {"name": "", "type": "REG_SZ", "data": "def"},
            {"name": 'q"uote\\d', "type": "REG_SZ", "data": 'C:\\a "b"'},
            {"name": "ş", "type": "REG_SZ", "data": "ğüş"},
            {"name": "n", "type": "REG_DWORD", "data": 4294967295},
            {"name": "e", "type": "REG_EXPAND_SZ", "data": "%PATH%"},
            {"name": "m", "type": "REG_MULTI_SZ", "data": ["a", "b"]},
            {"name": "b", "type": "REG_BINARY", "data": "00 ff"},
            {"name": "q", "type": "REG_QWORD", "data": 1},
            {"name": "gone", "delete": True}]},
        {"key": "HKEY_LOCAL_MACHINE\\Software\\Old", "delete": True},
    ]

    def test_round_trip(self):
        text = cel.build_reg(self.ENTRIES)
        self.assertTrue(text.startswith("Windows Registry Editor Version 5.00\r\n"))
        back = cel.parse_reg_file(text)
        self.assertEqual(len(back), 2)
        vals = {v["name"]: v for v in back[0]["values"]}
        self.assertEqual(vals[""]["data"], "def")
        self.assertEqual(vals['q"uote\\d']["data"], 'C:\\a "b"')
        self.assertEqual(vals["ş"]["data"], "ğüş")
        self.assertEqual(vals["n"]["data"], 4294967295)
        self.assertEqual(vals["e"], {"name": "e", "type": "REG_EXPAND_SZ", "data": "%PATH%", "delete": False})
        self.assertEqual(vals["m"]["data"], ["a", "b"])
        self.assertEqual(vals["b"]["data"], "00 ff")
        self.assertEqual(vals["q"]["data"], 1)
        self.assertTrue(vals["gone"]["delete"])
        self.assertTrue(back[1]["delete"])

    def test_utf16_file(self):
        raw = b"\xff\xfe" + cel.build_reg(self.ENTRIES).encode("utf-16-le")
        self.assertEqual(len(cel.parse_reg_file(cel.decode_reg_file(raw))), 2)

    def test_regedit4_and_aliases(self):
        back = cel.parse_reg_file('REGEDIT4\n\n[HKCU\\Software\\X]\n"a"="b"\n')
        self.assertEqual(back[0]["key"], "HKEY_CURRENT_USER\\Software\\X")

    def test_not_a_reg_file(self):
        with self.assertRaises(cel.Fail):
            cel.parse_reg_file("hello\n[x]\n")

    def test_bad_values_are_refused(self):
        with self.assertRaises(cel.Fail):
            cel.encode_value(cel.REG_DWORD, -1)
        with self.assertRaises(cel.Fail):
            cel.encode_value(cel.REG_DWORD, 2 ** 32)
        with self.assertRaises(cel.Fail):
            cel.encode_value(cel.REG_BINARY, "abc")
        self.assertEqual(cel.encode_value(cel.REG_DWORD, "0x10"), "dword:00000010")


def make_lnk(target, args="", workdir=""):
    """A shortcut with LinkInfo and unicode string data, as Wine writes."""
    flags = 0x2 | 0x80
    strings = b""
    if workdir:
        flags |= 0x10
        strings += struct.pack("<H", len(workdir)) + workdir.encode("utf-16-le")
    if args:
        flags |= 0x20
        strings += struct.pack("<H", len(args)) + args.encode("utf-16-le")
    header = struct.pack("<I16sI", 0x4C, b"\x01\x14\x02\x00" + b"\0" * 4 + b"\xc0" + b"\0" * 6 + b"F", flags)
    header += b"\0" * (0x4C - len(header))
    base = target.encode("latin-1") + b"\0"
    li_header = 0x1C
    body = struct.pack("<IIIIIII", 0, li_header, 1, 0, li_header, 0, li_header + len(base))
    info = body + base + b"\0"
    info = struct.pack("<I", len(info)) + info[4:]
    return header + info + strings


class Shortcuts(unittest.TestCase):
    def test_parse(self):
        lnk = cel.parse_lnk(make_lnk("C:\\Program Files\\FL\\FL64.exe", "-x", "C:\\Program Files\\FL"))
        self.assertEqual(lnk["target"], "C:\\Program Files\\FL\\FL64.exe")
        self.assertEqual(lnk["args"], "-x")
        self.assertEqual(lnk["workdir"], "C:\\Program Files\\FL")

    def test_garbage(self):
        with self.assertRaises(ValueError):
            cel.parse_lnk(b"nope")

    def test_no_icon_in_garbage(self):
        self.assertIsNone(cel.extract_icon(b"MZ" + b"\0" * 100))
        self.assertIsNone(cel.extract_icon(b"not a program"))


class Paths(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.prefix = os.path.join(self.tmp, "prefix")
        os.makedirs(os.path.join(self.prefix, "drive_c", "Program Files", "Image-Line"))
        os.makedirs(os.path.join(self.prefix, "dosdevices"))
        os.symlink("../drive_c", os.path.join(self.prefix, "dosdevices", "c:"))
        os.symlink("/", os.path.join(self.prefix, "dosdevices", "z:"))
        open(os.path.join(self.prefix, "drive_c", "Program Files", "Image-Line", "FL64.exe"), "w").close()

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_to_unix_ignores_case(self):
        p = cel.to_unix(self.prefix, "c:\\PROGRAM FILES\\image-line\\fl64.EXE")
        self.assertTrue(p.endswith("/Program Files/Image-Line/FL64.exe"))
        self.assertIsNone(cel.to_unix(self.prefix, "C:\\nope.exe"))
        self.assertIsNone(cel.to_unix(self.prefix, "Q:\\x.exe"))

    def test_to_unix_expands_variables(self):
        self.assertTrue(cel.to_unix(self.prefix, "%ProgramFiles%\\Image-Line\\FL64.exe"))

    def test_to_win(self):
        exe = os.path.join(self.prefix, "drive_c", "Program Files", "Image-Line", "FL64.exe")
        self.assertEqual(cel.to_win(self.prefix, exe), "C:\\Program Files\\Image-Line\\FL64.exe")
        self.assertEqual(cel.to_win(self.prefix, "/etc/hosts"), "Z:\\etc\\hosts")


class FakeProc(unittest.TestCase):
    def test_scan(self):
        tmp = tempfile.mkdtemp()
        try:
            def proc(pid, env, cmd):
                d = os.path.join(tmp, str(pid))
                os.makedirs(d)
                with open(os.path.join(d, "environ"), "wb") as f:
                    f.write(b"\0".join(env) + b"\0")
                with open(os.path.join(d, "cmdline"), "wb") as f:
                    f.write(b"\0".join(cmd) + b"\0")
            proc(10, [b"WINEPREFIX=/c/fl", b"HOME=/h"], [b"C:\\FL\\FL64.exe"])
            proc(11, [b"WINEPREFIX=/c/fl"], [b"C:\\windows\\system32\\services.exe"])
            proc(12, [b"WINEPREFIX=/c/fl"], [b"/usr/bin/wineserver"])
            proc(13, [b"HOME=/h"], [b"/usr/bin/bash"])
            proc(14, [b"WINEPREFIX=/c/fl"], [b"/usr/bin/python3", b"x.py"])
            proc(15, [b"WINEPREFIX=/c/fl"], [b"C:\\windows\\system32\\lsass.exe"])
            proc(16, [b"WINEPREFIX=/c/fl"], [b"C:\\Program Files (x86)\\Microsoft\\EdgeUpdate\\MicrosoftEdgeUpdate.exe", b"/c"])
            found = {p["pid"]: p for p in cel.scan_wine_procs(tmp)}
            # Windows' own background services are not programs that run.
            self.assertTrue(found[15]["system"])
            self.assertTrue(found[16]["system"])
            self.assertTrue(found[16]["background"])
            self.assertFalse(found[10]["background"])
            del found[15], found[16]
            self.assertEqual(sorted(found), [10, 11, 12])
            self.assertEqual(found[10]["name"], "FL64.exe")
            self.assertFalse(found[10]["system"])
            self.assertTrue(found[11]["system"])
            self.assertTrue(found[12]["system"])
        finally:
            shutil.rmtree(tmp)


class Embedded(unittest.TestCase):
    """FL Studio and friends need Wine's browser engine (Gecko) and .NET (Mono)."""
    RUNNER = {"wine": "/usr/bin/wine", "wineserver": "/usr/bin/wineserver", "bin": "/usr/bin"}

    def test_gecko_and_mono_are_on_by_default(self):
        env = cel.wine_env({"prefix": "/tmp/p", "options": {}}, self.RUNNER)
        self.assertNotIn("mshtml=", env["WINEDLLOVERRIDES"])
        self.assertNotIn("mscoree=", env["WINEDLLOVERRIDES"])
        env = cel.wine_env({"prefix": "/tmp/p", "options": {"skipMonoGecko": True}}, self.RUNNER)
        self.assertIn("mshtml=", env["WINEDLLOVERRIDES"])

    def test_missing_parts_of_a_prefix(self):
        tmp = tempfile.mkdtemp()
        try:
            self.assertEqual(cel.missing_runtime(tmp), ["gecko", "mono"])
            os.makedirs(os.path.join(tmp, "drive_c", "windows", "system32", "gecko", "2.47.4"))
            os.makedirs(os.path.join(tmp, "drive_c", "windows", "mono", "mono-2.0"))
            self.assertEqual(cel.missing_runtime(tmp), [])
        finally:
            shutil.rmtree(tmp)

    def test_windows_mark_a_program_that_shows_nothing(self):
        procs = [{"pid": 10, "name": "FL64.exe", "system": False}, {"pid": 11, "name": "services.exe", "system": True}]
        out = cel.mark_windows(procs, {10})
        self.assertTrue(out[0]["window"])
        self.assertFalse(out[1]["window"])
        self.assertIsNone(cel.mark_windows(procs, None)[0]["window"])

    def test_log_hints(self):
        self.assertEqual(cel.log_hint("err:mshtml:create_document Could not load embedded Gecko\n"), "gecko")
        self.assertEqual(cel.log_hint("Could not find Wine Gecko. HTML rendering will be disabled."), "gecko")
        self.assertEqual(cel.log_hint("err:mscoree:CLRRuntimeInfo_GetRuntimeHost Wine Mono is not installed"), "mono")
        self.assertEqual(cel.log_hint("wine: Unhandled page fault on read access"), "crash")
        self.assertEqual(cel.log_hint("fixme:ntdll:whatever"), "")


class Background(unittest.TestCase):
    def test_background_services_are_stopped_before_winetricks(self):
        procs = [{"pid": 7, "name": "MicrosoftEdgeUpdate.exe", "system": True, "background": True},
                 {"pid": 8, "name": "services.exe", "system": True, "background": False}]
        killed = []
        old_wp, old_kill = cel.wine_processes, cel.os.kill
        cel.wine_processes = lambda cfg, apps_only=False: [] if apps_only else procs
        cel.os.kill = lambda pid, sig: killed.append(pid)
        try:
            self.assertEqual(cel.stop_background({"prefix": "/x"}), ["MicrosoftEdgeUpdate.exe"])
        finally:
            cel.wine_processes, cel.os.kill = old_wp, old_kill
        self.assertEqual(killed, [7])


FAKE_WINE = r'''#!/usr/bin/env python3
# Stands in for wine: makes a prefix on wineboot, records every call.
import os, sys
prefix = os.environ["WINEPREFIX"]
with open(os.path.join(os.environ["SXM_FAKE_LOG"]), "a") as f:
    f.write(" ".join(sys.argv[1:]) + "\n")
if sys.argv[1:2] == ["wineboot"]:
    os.makedirs(os.path.join(prefix, "drive_c", "windows", "system32"), exist_ok=True)
    os.makedirs(os.path.join(prefix, "dosdevices"), exist_ok=True)
    for n in ("system.reg", "user.reg", "userdef.reg"):
        with open(os.path.join(prefix, n), "w") as f:
            f.write("WINE REGISTRY Version 2\n\n[Software\\\\Wine] 1\n")
'''


class Cellars(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        bin_dir = os.path.join(self.tmp, "bin")
        os.makedirs(bin_dir)
        for name, body in (("wine64", FAKE_WINE), ("wineserver", "#!/bin/sh\nexit 0\n")):
            p = os.path.join(bin_dir, name)
            with open(p, "w") as f:
                f.write(body)
            os.chmod(p, 0o755)
        self.log = os.path.join(self.tmp, "calls.log")
        self.env = dict(os.environ, SXM_CELLAR_HOME=os.path.join(self.tmp, "home"),
                        SXM_CELLAR_CACHE=os.path.join(self.tmp, "cache"), SXM_CELLAR_APPS=os.path.join(self.tmp, "apps"),
                        SXM_FAKE_LOG=self.log, PATH=bin_dir + os.pathsep + os.environ.get("PATH", ""))

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def cli(self, *args):
        p = subprocess.run([sys.executable, SCRIPT] + list(args), env=self.env, capture_output=True, text=True,
                           timeout=60)
        lines = [json.loads(line) for line in p.stdout.splitlines() if line.strip()]
        return lines[-1], lines[:-1]

    def test_create_list_rename_delete(self):
        res, steps = self.cli("create", json.dumps({"name": "FL Studio", "template": "music", "fonts": False, "dpi": 144}))
        self.assertTrue(res.get("ok"), res)
        self.assertEqual(res["cellar"], "fl-studio")
        self.assertTrue(any(s["step"] == "Ready" for s in steps))
        with open(self.log) as f:
            calls = f.read()
        self.assertIn("wineboot --init", calls)
        self.assertIn("regedit /S", calls)
        # A second one with the same name gets its own folder.
        res2, _ = self.cli("create", json.dumps({"name": "FL Studio", "template": "empty"}))
        self.assertEqual(res2["cellar"], "fl-studio-2")
        listed, _ = self.cli("list")
        self.assertEqual([c["id"] for c in listed["cellars"]], ["fl-studio", "fl-studio-2"])
        self.assertTrue(self.cli("rename", json.dumps({"cellar": "fl-studio-2", "name": "Deneme"}))[0]["ok"])
        listed, _ = self.cli("list")
        self.assertEqual([c["name"] for c in listed["cellars"]], ["Deneme", "FL Studio"])
        self.assertTrue(self.cli("delete", json.dumps({"cellar": "fl-studio-2"}))[0]["ok"])
        self.assertEqual(len(self.cli("list")[0]["cellars"]), 1)

    def test_nul_in_registry_and_shortcut_still_runs(self):
        # Installers write strings with extra NULs; Wine keeps them as \0 in
        # its registry files. FL Studio failed with "embedded null byte".
        self.cli("create", json.dumps({"name": "FL", "template": "empty"}))
        prefix = os.path.join(self.tmp, "home", "cellars", "fl", "prefix")
        if not os.path.isdir(prefix):
            prefix = json.load(open(os.path.join(self.tmp, "home", "cellars", "fl", "cellar.json")))["prefix"]
        fl = os.path.join(prefix, "drive_c", "Program Files", "Image-Line", "FL Studio 2026")
        os.makedirs(fl)
        open(os.path.join(fl, "FL64.exe"), "wb").close()
        menu = os.path.join(prefix, "drive_c", "ProgramData", "Microsoft", "Windows", "Start Menu", "Programs",
                            "Image-Line")
        os.makedirs(menu)
        with open(os.path.join(menu, "FL Studio 2026.lnk"), "wb") as f:
            f.write(make_lnk("C:\\Program Files\\Image-Line\\FL Studio 2026\\FL64.exe", "\0",
                             "C:\\Program Files\\Image-Line\\FL Studio 2026\0"))
        with open(os.path.join(prefix, "system.reg"), "a") as f:
            f.write('\n[Software\\\\Microsoft\\\\Windows\\\\CurrentVersion\\\\Uninstall\\\\FL Studio 2026] 1\n'
                    '"DisplayName"="FL Studio 2026\\0"\n'
                    '"DisplayIcon"="C:\\\\Program Files\\\\Image-Line\\\\FL Studio 2026\\\\FL64.exe\\0"\n'
                    '"InstallLocation"="C:\\\\Program Files\\\\Image-Line\\\\FL Studio 2026\\0"\n')
        progs, _ = self.cli("programs", json.dumps({"cellar": "fl"}))
        self.assertNotIn("error", progs, progs)
        fl64 = [p for p in progs["programs"] if p["exe"].endswith("FL64.exe")]
        self.assertEqual(len(fl64), 1, progs)
        self.assertNotIn("\0", json.dumps(fl64[0]))
        res, _ = self.cli("run", json.dumps({"cellar": "fl", "target": fl64[0]["id"]}))
        self.assertNotIn("error", res, res)
        # The program starts in the background; give the fake wine a moment.
        for _ in range(50):
            with open(self.log) as f:
                calls = f.read()
            if "FL64.exe" in calls:
                break
            time.sleep(0.1)
        self.assertIn("FL64.exe", calls)

    def test_diagnose_collects_windows_screens_sound(self):
        bin_dir = os.path.join(self.tmp, "bin")
        hypr = (
            "#!/usr/bin/env python3\n"
            "import json, sys\n"
            "a = sys.argv[1:]\n"
            "if a == ['version']: print('Hyprland 0.51.0')\n"
            "elif a[:2] == ['-j', 'monitors']: print(json.dumps([{'name': 'HDMI-A-1', 'width': 1920,"
            " 'height': 1080, 'refreshRate': 60.0, 'x': 0, 'y': 0, 'scale': 1.25, 'transform': 0}]))\n"
            "elif a[:2] == ['-j', 'clients']: print(json.dumps([{'class': 'fl64.exe', 'title': 'FL Studio 2026',"
            " 'at': [10, 20], 'size': [800, 600], 'monitor': 0, 'xwayland': True, 'pid': 1},"
            " {'class': 'kitty', 'title': 'shell', 'pid': 2}, {'class': 'steam', 'title': 'Steam', 'pid': 3, 'xwayland': True}]))\n"
            "elif a[:2] == ['-j', 'getoption']: print(json.dumps({'option': a[2], 'bool': True}))\n")
        pactl = "#!/bin/sh\necho 'Server Name: PulseAudio (on PipeWire 1.4.0)'\necho 'Default Sink: alsa_output.usb'\n"
        for name, body in (("hyprctl", hypr), ("pactl", pactl)):
            path = os.path.join(bin_dir, name)
            with open(path, "w") as f:
                f.write(body)
            os.chmod(path, 0o755)
        self.cli("create", json.dumps({"name": "FL", "template": "music", "fonts": False}))
        logs = os.path.join(self.tmp, "cache", "cellar", "logs")
        os.makedirs(logs, exist_ok=True)
        with open(os.path.join(logs, "fl-fl-studio.log"), "w") as f:
            f.write("# start\n# wine FL64.exe\n\nfine line\n0024:err:winediag:x drivers could not be enabled\n")
        prefix = os.path.join(self.tmp, "home", "cellars", "fl", "prefix")
        os.makedirs(os.path.join(prefix, "drive_c", "Program Files (x86)", "Microsoft", "EdgeWebView", "Application",
                                 "131.0.2903.70"))
        res, _ = self.cli("diagnose", json.dumps({"cellar": "fl"}))
        self.assertNotIn("error", res, res)
        text = res["text"]
        for want in ("Hyprland 0.51.0", "HDMI-A-1 1920x1080@60", "ölçek 1.25", "fl64.exe | FL Studio 2026",
                     "Server Name: PulseAudio (on PipeWire 1.4.0)", "drivers could not be enabled"):
            self.assertIn(want, text)
        self.assertNotIn("kitty", text)
        self.assertIn("steam | Steam | pid 3", text)
        self.assertIn("xwayland:force_zero_scaling = True", text)
        self.assertIn("bu kilerde çalışan yok", text)
        self.assertIn("webview2: 131.0.2903.70, windows kiler, argümanlar --no-sandbox --disable-gpu", text)
        self.assertNotIn("fine line", text)
        with open(res["path"], encoding="utf-8") as f:
            self.assertEqual(f.read(), text)

    def test_graphics_setting(self):
        self.cli("create", json.dumps({"name": "W", "template": "empty"}))
        bad, _ = self.cli("set", json.dumps({"cellar": "w", "key": "graphics", "value": "mac"}))
        self.assertEqual(bad["error"], "Unknown window system")
        res, _ = self.cli("set", json.dumps({"cellar": "w", "key": "graphics", "value": "wayland"}))
        self.assertNotIn("error", res, res)
        prefix = os.path.join(self.tmp, "home", "cellars", "w", "prefix")
        with open(os.path.join(prefix, "user.reg"), "a") as f:
            f.write('\n[Software\\\\Wine\\\\Drivers] 1\n"Graphics"="wayland,x11"\n')
        s, _ = self.cli("settings", json.dumps({"cellar": "w"}))
        self.assertEqual(s["settings"]["graphics"], "wayland")

    def test_programs_launcher_and_mounts(self):
        self.cli("create", json.dumps({"name": "Apps", "template": "empty"}))
        exe = os.path.join(self.tmp, "Tool.exe")
        open(exe, "wb").close()
        res, _ = self.cli("add-program", json.dumps({"cellar": "apps", "path": exe}))
        pid = res["program"]
        progs, _ = self.cli("programs", json.dumps({"cellar": "apps"}))
        self.assertEqual(progs["programs"][0]["name"], "Tool")
        self.assertTrue(progs["programs"][0]["pinned"])
        res, _ = self.cli("launcher", json.dumps({"cellar": "apps", "program": pid, "on": True}))
        with open(res["path"]) as f:
            desktop = f.read()
        self.assertIn("StartupWMClass=tool.exe", desktop)
        self.assertIn("run apps " + pid, desktop)
        self.cli("launcher", json.dumps({"cellar": "apps", "program": pid, "on": False}))
        self.assertFalse(os.path.exists(res["path"]))
        res, _ = self.cli("mount", json.dumps({"cellar": "apps", "letter": "m", "path": self.tmp}))
        self.assertIn("M", [m["letter"] for m in res["mounts"]])
        self.assertIn("error", self.cli("mount", json.dumps({"cellar": "apps", "letter": "c", "path": self.tmp}))[0])
        self.assertIn("error", self.cli("unmount", json.dumps({"cellar": "apps", "letter": "z"}))[0])

    def test_a_run_first_puts_gecko_and_mono_into_an_old_cellar(self):
        self.cli("create", json.dumps({"name": "FL", "template": "music", "fonts": False}))
        exe = os.path.join(self.tmp, "FL64.exe")
        open(exe, "wb").close()
        res, _ = self.cli("add-program", json.dumps({"cellar": "fl", "path": exe}))
        res_id = res["program"]
        open(self.log, "w").close()
        res, _ = self.cli("run", json.dumps({"cellar": "fl", "target": res_id}))
        self.assertTrue(res.get("ok"), res)
        self.assertEqual(res.get("prepared"), ["gecko", "mono"])
        with open(self.log) as f:
            calls = f.read().splitlines()
        self.assertIn("wineboot -u", calls)
        # Only once: the next run starts straight away.
        res, _ = self.cli("run", json.dumps({"cellar": "fl", "target": exe}))
        self.assertFalse(res.get("prepared"))
        with open(self.log) as f:
            self.assertEqual(f.read().count("wineboot -u"), 1)
        log, _ = self.cli("log", json.dumps({"cellar": "fl", "label": "FL64.exe"}))
        self.assertTrue(log.get("ok"), log)
        self.assertIn("WINEPREFIX=", log["text"])
        # Started from the app menu: only the exe name is known.
        res, _ = self.cli("run", json.dumps({"cellar": "fl", "target": res_id}))
        log, _ = self.cli("log", json.dumps({"cellar": "fl", "label": "", "exe": "FL64.exe"}))
        self.assertTrue(log.get("ok"), log)
        self.assertIn("FL64.exe", log["text"])

    def test_errors_are_one_line(self):
        res, _ = self.cli("info", json.dumps({"cellar": "../etc"}))
        self.assertEqual(res["error"], "No such cellar")
        res, _ = self.cli("nope")
        self.assertEqual(res["error"], "Unknown command")
        res, _ = self.cli("create", "not json")
        self.assertIn("error", res)


NET_PROBE = r"""#include <stdio.h>
#include <ifaddrs.h>
#include <net/if.h>
int main(void)
{
    struct if_nameindex *l = if_nameindex();
    for (int i = 0; l && l[i].if_index; i++)
        printf("i %s\n", l[i].if_name);
    if_freenameindex(l);
    for (int r = 0; r < 50; r++) {
        struct ifaddrs *a = 0;
        if (getifaddrs(&a))
            return 1;
        if (!r)
            for (struct ifaddrs *x = a; x; x = x->ifa_next)
                printf("a %s\n", x->ifa_name);
        freeifaddrs(a);
    }
    return 0;
}
"""
REAL_NET_LIB = cel.net_lib


class Patched(unittest.TestCase):
    """Module functions with what they look at (processes, windows) swapped out."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.saved = {}
        # Nothing a test does lands in the real cache, and a watched
        # program quitting doesn't wait for a real wineserver.
        self.patch("CACHE_DIR", os.path.join(self.tmp, "cache"))
        self.patch("LOGS", os.path.join(self.tmp, "cache", "logs"))
        self.patch("settle_after_quit", lambda cfg, sleep=None: None)
        self.patch("net_lib", lambda cfg, src=None: None)
        self.patch("hypr_events", lambda: None)

    def tearDown(self):
        for k, v in self.saved.items():
            setattr(cel, k, v)
        shutil.rmtree(self.tmp)

    def patch(self, name, value):
        self.saved.setdefault(name, getattr(cel, name))
        setattr(cel, name, value)


class Env(Patched):
    def test_webview2_args_default_and_kept(self):
        self.patch("find_runner", lambda _r: {"wine": "/w", "wineserver": "/ws", "bin": "/b"})
        cfg = {"prefix": "/p", "options": {}, "env": {}}
        env = cel.wine_env(cfg)
        self.assertEqual(env["WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS"], "--no-sandbox --disable-gpu")
        cfg["env"] = {"WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS": "--mine"}
        self.assertEqual(cel.wine_env(cfg)["WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS"], "--mine")


class WebView2(Patched):
    def prefix(self, installed=True, version=None):
        pre = os.path.join(self.tmp, "prefix")
        os.makedirs(os.path.join(pre, "drive_c"), exist_ok=True)
        if installed:
            os.makedirs(os.path.join(pre, "drive_c", "Program Files (x86)", "Microsoft", "EdgeWebView", "Application"))
        reg = "WINE REGISTRY Version 2\n\n[Software\\\\Wine] 1\n"
        if version:
            reg += '\n[Software\\\\Wine\\\\AppDefaults\\\\msedgewebview2.exe] 1\n"Version"="%s"\n' % version
        with open(os.path.join(pre, "user.reg"), "w") as f:
            f.write(reg)
        return {"prefix": pre}

    def test_sets_windows_7_once(self):
        calls = []
        self.patch("apply_reg", lambda cfg, entries, wait=True: calls.append(entries))
        self.assertTrue(cel.webview2_compat(self.prefix()))
        self.assertEqual(calls[0][0]["key"], "HKEY_CURRENT_USER\\Software\\Wine\\AppDefaults\\msedgewebview2.exe")
        self.assertEqual(calls[0][0]["values"][0]["data"], "win7")

    def test_leaves_alone_without_webview2_or_when_set(self):
        self.patch("apply_reg", lambda *a, **k: self.fail("should not write"))
        self.assertFalse(cel.webview2_compat(self.prefix(installed=False)))
        shutil.rmtree(os.path.join(self.tmp, "prefix"))
        self.assertFalse(cel.webview2_compat(self.prefix(version="win10")))


class BlankWindows(Patched):
    def win(self, addr, pid=7, title="", size=(800, 800), ws="1"):
        return {"address": addr, "pid": pid, "title": title, "size": list(size), "workspace": {"name": ws}}

    def test_only_big_untitled_windows_of_the_program(self):
        wins = [self.win("0x1"), self.win("0x2", title="FL Studio 2026"), self.win("0x3", size=(120, 40)),
                self.win("0x4", pid=99), self.win("0x5", ws="special:sxmcellar")]
        self.assertEqual([c["address"] for c in cel.blank_windows(wins, {7})], ["0x1"])
        other = dict(self.win("0x6", pid=55), **{"class": "fl64.exe"})
        self.assertEqual([c["address"] for c in cel.blank_windows([other], {7}, "FL64.exe")], ["0x6"])

    def test_hides_after_it_stays_and_stops_when_the_program_quits(self):
        t = [0.0]
        runs = [True] * 6 + [False] * 22
        hidden = []
        self.patch("load_cellar", lambda _c: {"id": "fl", "prefix": "/p"})
        self.patch("wine_processes", lambda cfg, apps_only=False: [{"pid": 7, "name": "FL64.exe"}] if runs.pop(0) else [])
        # A splash comes and goes after one look; the blank window stays.
        looks = [[self.win("0x9"), self.win("0x1")], [self.win("0x1")], [self.win("0x1")], [self.win("0x1")],
                 [self.win("0x1")], []]
        self.patch("hypr_clients", lambda: looks.pop(0) if looks else [])
        self.patch("hide_window", lambda a: hidden.append(a) or True)
        self.patch("xsync", lambda: None)

        def sleep(d):
            t[0] += d
        res = cel.cmd_watch_blank({"cellar": "fl", "exe": "FL64.exe"}, sleep=sleep, now=lambda: t[0], limit=600)
        self.assertEqual(hidden, ["0x1"])
        self.assertEqual(res["hidden"], ["0x1"])
        # Gone for half a minute after it ran: quit, not starting itself again.
        self.assertLess(t[0], 60)
        self.assertEqual(runs, [False])

    def test_waits_through_fl_starting_itself_again(self):
        t = [0.0]
        # Runs, gone for 15 s (FL Studio restarting after an unlock), runs again.
        runs = [True] * 4 + [False] * 10 + [True] * 4 + [False] * 30
        self.patch("load_cellar", lambda _c: {"id": "fl", "prefix": "/p", "options": {"showBlank": True}})
        self.patch("wine_processes", lambda cfg, apps_only=False: [{"pid": 7, "name": "FL64.exe"}] if runs.pop(0) else [])
        self.patch("hypr_clients", lambda: [])
        self.patch("xsync", lambda: None)
        self.patch("license_log", lambda cfg, when, state=None: None)
        cel.cmd_watch_blank({"cellar": "fl", "exe": "FL64.exe"}, sleep=lambda d: t.__setitem__(0, t[0] + d),
                            now=lambda: t[0], limit=600)
        self.assertLess(len(runs), 30)  # it saw the second run

    def test_a_hidden_window_that_gets_a_title_comes_back(self):
        clients = [{"class": "fl64.exe", "title": "Fruity Limiter", "address": "0x2",
                    "workspace": {"name": "special:sxmcellar"}},
                   {"class": "fl64.exe", "title": "", "address": "0x3", "workspace": {"name": "special:sxmcellar"}},
                   {"class": "fl64.exe", "title": "FL Studio", "address": "0x4", "workspace": {"name": "1"}},
                   {"class": "kitty", "title": "x", "address": "0x5", "workspace": {"name": "special:sxmcellar"}}]
        self.assertEqual([c["address"] for c in cel.titled_hidden(clients, "FL64.exe")], ["0x2"])
        self.assertEqual(cel.BLANK_WORKSPACE, "special:sxmcellar")
        calls = []
        self.patch("_out", lambda cmd: calls.append(cmd) or ('{"id": 3}' if "activeworkspace" in cmd else "ok"))
        self.patch("HOME", self.tmp)
        os.environ.pop("XDG_CONFIG_HOME", None)
        self.assertTrue(cel.show_window("0x2"))
        self.assertEqual(calls[-1], ["hyprctl", "dispatch", "movetoworkspacesilent 3,address:0x2"])
        self.assertFalse(cel.show_window("0x2; rm"))

    def test_event_socket_names_untitled_windows_of_the_program(self):
        lines = [b"openwindow>>5e1a,1,FL64.exe,", b"openwindow>>5e1b,1,FL64.exe,FL Studio 2026",
                 b"openwindow>>5e1c,1,kitty,", b"windowtitlev2>>5e1a,x", b"openwindow>>zz;rm,1,FL64.exe,",
                 "openwindow>>0x77,2,fl64.exe, "]
        self.assertEqual(cel.opened_untitled(lines, "FL64.exe"), {"0x5e1a", "0x77"})

    def test_event_socket_reads_lines_as_they_come(self):
        import socket as so
        import threading
        path = os.path.join(self.tmp, "s.sock")
        srv = so.socket(so.AF_UNIX, so.SOCK_STREAM)
        srv.bind(path)
        srv.listen(1)

        def serve():
            c, _ = srv.accept()
            c.sendall(b"activewindow>>kitty,x\nopenwindow>>5e1a,1,FL64.e")
            time.sleep(0.1)
            c.sendall(b"xe,\n")
            time.sleep(0.3)
            c.close()
        th = threading.Thread(target=serve)
        th.start()
        ev = cel.HyprEvents(path)
        self.assertEqual(ev.wait(3, "FL64.exe"), {"0x5e1a"})
        self.assertTrue(ev.alive())
        self.assertEqual(ev.wait(1, "FL64.exe"), set())  # closed: plain waiting from here
        self.assertFalse(ev.alive())
        th.join()
        srv.close()

    def test_a_panel_that_opened_untitled_goes_at_once(self):
        t = [0.0]
        runs = [True] * 3 + [False] * 30
        hidden = []
        self.patch("load_cellar", lambda _c: {"id": "fl", "prefix": "/p"})
        self.patch("wine_processes", lambda cfg, apps_only=False: [{"pid": 7, "name": "FL64.exe"}] if runs.pop(0) else [])
        looks = [[], [self.win("0x1")], [self.win("0x1", ws="special:sxmcellar"), self.win("0x2")]]
        self.patch("hypr_clients", lambda: looks.pop(0) if looks else [])
        self.patch("hide_window", lambda a: hidden.append((a, t[0])) or True)
        self.patch("xsync", lambda: None)

        class Events:
            opened = [{"0x1"}, set()]
            closed = False

            def alive(self):
                return True

            def wait(self, timeout, exe):
                t[0] += 0.1
                return self.opened.pop(0) if self.opened else (t.__setitem__(0, t[0] + timeout) or set())

            def close(self):
                Events.closed = True
        self.patch("hypr_events", lambda: Events())
        cel.cmd_watch_blank({"cellar": "fl", "exe": "FL64.exe"}, sleep=lambda d: t.__setitem__(0, t[0] + d),
                            now=lambda: t[0], limit=600)
        # The one the socket saw open goes on the next look; one only
        # seen by looking waits as before (and here the program quit first).
        self.assertEqual([a for a, _ in hidden], ["0x1"])
        self.assertLess(hidden[0][1], 0.5)
        self.assertTrue(Events.closed)

    def test_no_watcher_off_hyprland(self):
        self.patch("which", lambda n: "/usr/bin/" + n)
        os.environ.pop("HYPRLAND_INSTANCE_SIGNATURE", None)
        self.assertIsNone(cel.watch_blank({"id": "fl", "options": {}}, "FL64.exe"))

    def test_shown_blank_windows_still_get_synced(self):
        t = [0.0]
        runs = [True] * 4 + [False] * 50
        self.patch("load_cellar", lambda _c: {"id": "fl", "prefix": "/p", "options": {"showBlank": True}})
        self.patch("wine_processes", lambda cfg, apps_only=False: [{"pid": 7, "name": "FL64.exe"}] if runs.pop(0) else [])
        self.patch("hypr_clients", lambda: [])
        self.patch("hide_window", lambda addr: self.fail("hiding is off"))
        quits = []
        self.patch("settle_after_quit", lambda cfg, sleep: quits.append("settled"))
        self.patch("license_log", lambda cfg, when: quits.append(when))
        told = []

        class FakeX:
            def windows(self):
                return {5: (22, 62, 931, 924, 0)}

            def notify(self, xid, geo):
                told.append((xid, geo))
        self.patch("xsync", lambda: FakeX())
        self.patch("sync_logger", lambda cfg: None)
        cel.cmd_watch_blank({"cellar": "fl", "exe": "FL64.exe"}, sleep=lambda d: t.__setitem__(0, t[0] + d),
                            now=lambda: t[0], limit=600)
        # Seen, then stayed put: told; the next look rests; then told again.
        self.assertEqual(told, [(5, (22, 62, 931, 924, 0))] * 2)
        # FL Studio quit: Wine gets to save, then the unlock trail is noted.
        self.assertEqual(quits, ["settled", "kapanış"])


    def test_link_schemes_picked_up_while_running(self):
        t = [0.0]
        runs = [True] * 30 + [False] * 50
        self.patch("load_cellar", lambda _c: {"id": "fl", "prefix": "/p", "options": {"showBlank": True,
                                                                                    "noWindowSync": True}})
        self.patch("wine_processes", lambda cfg, apps_only=False: [{"pid": 7, "name": "FL64.exe"}] if runs.pop(0) else [])
        self.patch("sync_logger", lambda cfg: None)
        synced = []
        self.patch("sync_url_handlers", lambda cfg: synced.append(cfg["id"]))
        cel.cmd_watch_blank({"cellar": "fl", "exe": "FL64.exe"}, sleep=lambda d: t.__setitem__(0, t[0] + d),
                            now=lambda: t[0], limit=600)
        self.assertGreaterEqual(len(synced), 3)

class WindowSync(Patched):
    def test_tells_wine_once_a_window_stays_put(self):
        told, logged = [], []

        class FakeX:
            looks = [{1: (0, 0, 800, 600, 0)}, {1: (22, 62, 931, 924, 0)}, {1: (22, 62, 931, 924, 0)},
                     {1: (22, 62, 931, 924, 0)}, {1: (22, 62, 931, 924, 0)}, {}]

            def windows(self):
                return self.looks.pop(0)

            def notify(self, xid, geo):
                told.append(geo)
        xs, last, sent = FakeX(), {}, {}
        for _ in range(6):
            cel.sync_windows(xs, last, sent, logged.append)
        self.assertEqual(told, [(22, 62, 931, 924, 0)] * 2)
        self.assertEqual(logged, ["0x1 931x924+22+62"])
        self.assertEqual(sent, {})

    def test_real_x_when_there_is_a_display(self):
        if not os.environ.get("DISPLAY"):
            self.skipTest("no X display")
        xs = cel.xsync()
        if xs:
            self.assertIsInstance(xs.windows(), dict)
            self.assertIsInstance(xs.describe(), list)


class ImageLineKeys(Patched):
    def test_names_and_counts_only(self):
        pre = os.path.join(self.tmp, "p")
        os.makedirs(pre)
        with open(os.path.join(pre, "user.reg"), "w") as f:
            f.write('WINE REGISTRY Version 2\n\n[Software\\\\Image-Line\\\\Registrations] 1\n'
                    '"Secret"="do-not-show"\n"Other"="x"\n\n[Software\\\\Wine] 1\n')
        lines = cel.image_line_keys({"prefix": pre})
        text = "\n".join(lines)
        self.assertIn("HKCU\\Software\\Image-Line\\Registrations (2 değer)", text)
        self.assertNotIn("do-not-show", text)
        self.assertNotIn("Secret", text)
        self.assertIn("yok", "\n".join(cel.image_line_keys({"prefix": self.tmp})))


class XWindows(Patched):
    def test_x_place_frame_and_state(self):
        class FakeX:
            def describe(self):
                return [{"xid": 0x1200006, "geo": (2327, 62, 931, 924, 0), "title": "FL Studio 2026",
                         "extents": [0, 0, 23, 0], "state": ["maximized_vert"]},
                        {"xid": 0x1200007, "geo": (0, 0, 800, 800, 0), "title": "", "extents": None, "state": []}]
        lines = cel.x_windows(xs=FakeX())
        self.assertEqual(lines[0], "## X pencereleri (2)")
        self.assertEqual(lines[1], "- 0x1200006 FL Studio 2026 | X 931x924+2327+62 | çerçeve 0,0,23,0 | maximized_vert")
        self.assertEqual(lines[2], "- 0x1200007 (adsız) | X 800x800+0+0 | çerçeve yok | -")

    def test_without_x(self):
        self.patch("xsync", lambda: None)
        self.assertIn("bağlanılamadı", cel.x_windows()[0])


class X11Decorations(WebView2):
    def test_sets_decorated_off_once_on_hyprland(self):
        calls = []
        self.patch("apply_reg", lambda cfg, entries, wait=True: calls.append(entries))
        os.environ["HYPRLAND_INSTANCE_SIGNATURE"] = "x"
        try:
            self.assertTrue(cel.x11_compat(self.prefix()))
            self.assertEqual(calls[0][0]["key"], "HKEY_CURRENT_USER\\Software\\Wine\\X11 Driver")
            self.assertEqual(calls[0][0]["values"][0], {"name": "Decorated", "type": "REG_SZ", "data": "N"})
            shutil.rmtree(os.path.join(self.tmp, "prefix"))
            pre = self.prefix()
            with open(os.path.join(pre["prefix"], "user.reg"), "a") as f:
                f.write('\n[Software\\\\Wine\\\\X11 Driver] 1\n"Decorated"="Y"\n')
            self.assertFalse(cel.x11_compat(pre))
        finally:
            os.environ.pop("HYPRLAND_INSTANCE_SIGNATURE", None)
        shutil.rmtree(os.path.join(self.tmp, "prefix"))
        self.assertFalse(cel.x11_compat(self.prefix()))
        self.assertEqual(len(calls), 1)


class UrlHandlers(Patched):
    SYSTEM = ('WINE REGISTRY Version 2\n\n'
              '[Software\\\\Classes\\\\flstudio] 1\n@="URL:FL Studio"\n"URL Protocol"=""\n\n'
              '[Software\\\\Classes\\\\flstudio\\\\shell\\\\open\\\\command] 1\n'
              '@="\\"C:\\\\Program Files\\\\Image-Line\\\\FL Studio\\\\FL64.exe\\" \\"%1\\""\n\n'
              '[Software\\\\Classes\\\\http] 1\n"URL Protocol"=""\n\n'
              '[Software\\\\Classes\\\\http\\\\shell\\\\open\\\\command] 1\n@="winebrowser \\"%1\\""\n\n'
              '[Software\\\\Classes\\\\noopen] 1\n"URL Protocol"=""\n\n'
              '[Software\\\\Classes\\\\.flp] 1\n@="FLStudio.Project"\n')

    def setUp(self):
        super().setUp()
        pre = os.path.join(self.tmp, "prefix")
        os.makedirs(pre)
        with open(os.path.join(pre, "system.reg"), "w") as f:
            f.write(self.SYSTEM)
        with open(os.path.join(pre, "user.reg"), "w") as f:
            f.write("WINE REGISTRY Version 2\n")
        self.cfg = {"id": "fl", "name": "FL", "prefix": pre, "options": {}}
        self.apps = os.path.join(self.tmp, "apps")
        self.patch("APPS", self.apps)
        self.ran = []
        self.patch("_out", lambda cmd, timeout=5: self.ran.append(cmd) or "")
        self.patch("which", lambda name: "/usr/bin/" + name)

    def test_only_program_schemes(self):
        self.assertEqual(sorted(cel.url_protocols(self.cfg)), ["flstudio"])

    def test_entry_written_once_and_made_default(self):
        self.assertEqual(cel.sync_url_handlers(self.cfg), ["flstudio"])
        path = cel.url_handler_path("fl", "flstudio")
        text = open(path).read()
        self.assertIn("MimeType=x-scheme-handler/flstudio;", text)
        self.assertIn("open-url fl %u", text)
        self.assertIn("NoDisplay=true", text)
        self.assertIn(["xdg-mime", "default", os.path.basename(path), "x-scheme-handler/flstudio"], self.ran)
        self.ran.clear()
        cel.sync_url_handlers(self.cfg)
        self.assertEqual(self.ran, [])

    def test_someone_elses_default_stays(self):
        self.patch("_out", lambda cmd, timeout=5: self.ran.append(cmd) or ("other.desktop\n" if "query" in cmd else ""))
        cel.sync_url_handlers(self.cfg)
        self.assertFalse([c for c in self.ran if c[:2] == ["xdg-mime", "default"]])

    def test_off_removes_entries(self):
        cel.sync_url_handlers(self.cfg)
        self.cfg["options"]["noUrlHandlers"] = True
        self.assertEqual(cel.sync_url_handlers(self.cfg), [])
        self.assertFalse(os.path.exists(cel.url_handler_path("fl", "flstudio")))

    def test_open_url_starts_registered_link_only(self):
        started = []
        self.patch("load_cellar", lambda cid: self.cfg)
        self.patch("launch", lambda cfg, argv, cwd, label, env_extra=None, wrap=True, shown=None: (
            started.append((argv, label, wrap, shown)) or (type("P", (), {"pid": 7})(), "/log")))
        self.patch("wine_processes", lambda cfg, apps_only=False: [{"pid": 3, "name": "FL64.exe"}])
        r = cel.cmd_open_url({"cellar": "fl", "url": "flstudio://unlock?t=1"})
        self.assertEqual(r["scheme"], "flstudio")
        # The link goes to Wine; the log names only its scheme.
        self.assertEqual(started, [(["start", "flstudio://unlock?t=1"], "url-flstudio", False,
                                    ["start", "flstudio:<gizli>"])])
        with open(os.path.join(cel.LOGS, "lisans-fl.log")) as f:
            trail = f.read()
        self.assertIn("giriş bağlantısı geldi (flstudio, FL açık: evet)", trail)
        self.assertNotIn("unlock", trail)
        for bad in ("https://example.com", "other://x", "flstudio://a\nb", "nolink"):
            with self.assertRaises(cel.Fail) as e:
                cel.cmd_open_url({"cellar": "fl", "url": bad + "?longtermtoken=SeCrEt"})
            self.assertNotIn("SeCrEt", str(e.exception) + str(getattr(e.exception, "detail", "")))

    def test_launch_log_header_shows_what_it_is_told(self):
        self.patch("find_runner", lambda r: {"wine": "/usr/bin/wine", "wineserver": "/ws", "bin": "/b"})
        self.patch("save_cellar", lambda cfg: None)
        self.patch("wine_env", lambda cfg, runner=None, extra=None: {})

        class P:
            pid = 9

            def __init__(self, *a, **k):
                pass
        self.patch("subprocess", type("S", (), {"Popen": P, "DEVNULL": None, "STDOUT": None}))
        _p, log = cel.launch(self.cfg, ["start", "flstudio:longtermtoken=SeCrEt"], self.tmp, "url-flstudio",
                             wrap=False, shown=["start", "flstudio:<gizli>"])
        with open(log) as f:
            head = f.read()
        self.assertIn("/usr/bin/wine start flstudio:<gizli>", head)
        self.assertNotIn("SeCrEt", head)

    def test_old_link_logs_lose_the_token(self):
        os.makedirs(cel.LOGS)
        path = os.path.join(cel.LOGS, "fl-url-flstudio.log")
        with open(path, "w") as f:
            f.write("# /usr/bin/wine start flstudio:longtermtoken=SeCrEt.x-1&u=2\nerr: something\n")
        other = os.path.join(cel.LOGS, "fl-fl64.exe.log")
        with open(other, "w") as f:
            f.write("plain\n")
        cel.scrub_url_logs(self.cfg)
        text = open(path).read()
        self.assertNotIn("SeCrEt", text)
        self.assertIn("start flstudio:<gizli>", text)
        self.assertIn("err: something", text)
        self.assertEqual(open(other).read(), "plain\n")

    def test_hide_secrets(self):
        text = ("wine start flstudio:longtermtoken=SeCrEt&x=1\nXDG_SESSION_TYPE=wayland\n"
                "https://accounts.example.com/cb?code=SeCrEt done\n\"refresh_token\": \"SeCrEt\"\n"
                "myapp://cb/SeCrEt and refresh_token=SeCrEt\nX11 Driver: Decorated=N, Managed=Y\n")
        out = cel.hide_secrets(text, ["myapp"])
        self.assertNotIn("SeCrEt", out)
        for kept in ("XDG_SESSION_TYPE=wayland", "https://accounts.example.com/cb?<gizli> done",
                     "Decorated=N, Managed=Y", "flstudio:<gizli>", "myapp:<gizli>"):
            self.assertIn(kept, out)

    def test_diagnostics_hide_the_link_of_the_last_log(self):
        os.makedirs(cel.LOGS)
        with open(os.path.join(cel.LOGS, "fl-url-flstudio.log"), "w") as f:
            f.write("# /usr/bin/wine start flstudio:longtermtoken=SeCrEt\nerr:shell: failed flstudio:longtermtoken=SeCrEt\n")
        self.patch("find_runner", lambda r: {"id": "x", "version": "wine-9"})
        self.patch("read_settings", lambda cfg: {"winver": "win10", "audio": "", "dpi": 96})
        self.patch("wine_processes", lambda cfg, apps_only=False: [])
        self.patch("scan_wine_procs", lambda: [])
        self.patch("x_windows", lambda: [])
        self.patch("window_pids", lambda: {})
        self.patch("find_wineasio", lambda: "")
        text = cel.diagnose_text(self.cfg)
        self.assertNotIn("SeCrEt", text)
        self.assertIn("flstudio:<gizli>", text)
        self.assertIn('açan komut: "C:\\Program Files\\Image-Line\\FL Studio\\FL64.exe" "%1"', text)

    def test_command_line_form(self):
        seen = []
        self.patch("COMMANDS", dict(cel.COMMANDS, **{"open-url": lambda a: seen.append(a) or {}}))
        self.patch("emit", lambda obj: None)
        self.assertEqual(cel.main(["open-url", "fl", "flstudio://x"]), 0)
        self.assertEqual(seen, [{"cellar": "fl", "url": "flstudio://x"}])

    def test_diagnostics_line(self):
        cel.sync_url_handlers(self.cfg)
        lines = cel.url_lines(self.cfg)
        self.assertEqual(lines[1], "  flstudio: bağlı")


class FlLicenseHint(Patched):
    def test_registration_file_is_marked(self):
        pre = os.path.join(self.tmp, "prefix")
        os.makedirs(pre)
        for h in ("user.reg", "system.reg"):
            with open(os.path.join(pre, h), "w") as f:
                f.write("WINE REGISTRY Version 2\n")
        cfg = {"id": "fl", "prefix": pre, "options": {}}
        self.patch("load_cellar", lambda cid: cfg)
        reg = os.path.join(self.tmp, "k.reg")
        with open(reg, "w") as f:
            f.write('REGEDIT4\n\n[HKEY_CURRENT_USER\\Software\\Image-Line\\Registrations]\n"X"="y"\n')
        self.assertTrue(cel.cmd_reg_preview({"cellar": "fl", "file": reg})["flLicense"])
        with open(reg, "w") as f:
            f.write('REGEDIT4\n\n[HKEY_CURRENT_USER\\Software\\Other]\n"X"="y"\n')
        self.assertFalse(cel.cmd_reg_preview({"cellar": "fl", "file": reg})["flLicense"])


class MidiPorts(Patched):
    def prefix(self, extra=""):
        pre = os.path.join(self.tmp, "prefix")
        os.makedirs(pre, exist_ok=True)
        with open(os.path.join(pre, "user.reg"), "w") as f:
            f.write("WINE REGISTRY Version 2\n\n[Software\\\\Image-Line\\\\FL Studio 26] 1\n" + extra)
        return {"id": "fl", "prefix": pre, "options": {}}

    def setUp(self):
        super().setUp()
        self.calls = []
        self.procs = []
        self.patch("apply_reg", lambda cfg, entries, wait=True: self.calls.append(entries))
        self.patch("wine_processes", lambda cfg, apps_only=False: self.procs)

    def test_pipewire_ports_off_real_devices_kept(self):
        cfg = self.prefix('\n[Software\\\\Image-Line\\\\FL Studio 26\\\\Devices\\\\MIDI input\\\\PipeWire-System - input] 1\n'
                          '"Enabled"=dword:00000001\n'
                          '\n[Software\\\\Image-Line\\\\FL Studio 26\\\\Devices\\\\MIDI input\\\\Akai MPK - input] 1\n'
                          '"Enabled"=dword:00000001\n')
        off = cel.midi_compat(cfg)
        self.assertEqual(sorted(off), ["FL Studio 26: PipeWire-RT-Event - input", "FL Studio 26: PipeWire-System - input"])
        keys = {e["key"].rsplit("\\", 1)[1]: e["values"][0] for e in self.calls[0]}
        self.assertEqual(keys["PipeWire-System - input"], {"name": "Enabled", "type": "REG_DWORD", "data": 0})
        self.assertEqual(keys["PipeWire-RT-Event - input"], {"name": "Enabled", "type": "REG_SZ", "data": "0"})
        self.assertNotIn("Akai MPK - input", keys)

    def test_nothing_when_off_running_or_no_fl(self):
        cfg = self.prefix(''.join('\n[Software\\\\Image-Line\\\\FL Studio 26\\\\Devices\\\\MIDI input\\\\%s] 1\n"Enabled"="0"\n' % n
                                  for n in cel.PIPEWIRE_MIDI))
        self.assertEqual(cel.midi_compat(cfg), [])
        cfg = self.prefix()
        self.procs = [{"name": "FL64.exe", "pid": 1}]
        self.assertEqual(cel.midi_compat(cfg), [])
        self.procs = []
        with open(os.path.join(cfg["prefix"], "user.reg"), "w") as f:
            f.write("WINE REGISTRY Version 2\n")
        self.assertEqual(cel.midi_compat(cfg), [])
        self.assertEqual(self.calls, [])


class NoShape(Patched):
    def cfg(self, graphics=None):
        pre = os.path.join(self.tmp, "prefix")
        os.makedirs(pre, exist_ok=True)
        reg = "WINE REGISTRY Version 2\n"
        if graphics:
            reg += '\n[Software\\\\Wine\\\\Drivers] 1\n"Graphics"="%s"\n' % graphics
        with open(os.path.join(pre, "user.reg"), "w") as f:
            f.write(reg)
        return {"id": "fl", "prefix": pre, "options": {}}

    def test_builds_once_and_exports_the_shape_calls(self):
        if not (cel.which("cc") or cel.which("gcc")):
            self.skipTest("no C compiler")
        self.patch("CACHE_DIR", os.path.join(self.tmp, "cache"))
        out = cel.noshape_lib(self.cfg())
        self.assertTrue(out and os.path.isfile(out))
        nm = subprocess.run(["nm", "-D", out], capture_output=True, text=True).stdout if cel.which("nm") else ""
        for name in ("XShapeCombineMask", "XShapeCombineRectangles"):
            if nm:
                self.assertIn(name, nm)
        self.patch("subprocess", None)  # a second call must not build again
        self.assertEqual(cel.noshape_lib(self.cfg()), out)

    def test_not_with_the_wayland_driver_or_without_a_compiler(self):
        self.patch("CACHE_DIR", os.path.join(self.tmp, "cache"))
        self.assertIsNone(cel.noshape_lib(self.cfg("wayland,x11")))
        self.patch("which", lambda name: None)
        self.assertIsNone(cel.noshape_lib(self.cfg()))

    def test_launch_preloads_it_for_programs_only(self):
        self.patch("find_runner", lambda _r: {"wine": "/w", "wineserver": "/ws", "bin": "/b"})
        self.patch("noshape_lib", lambda cfg: "/c/noshape.so")
        self.patch("save_cellar", lambda cfg: None)
        self.patch("LOGS", os.path.join(self.tmp, "logs"))
        seen = []

        class P:
            pid = 1

        def popen(cmd, env=None, **kw):
            seen.append(env.get("LD_PRELOAD"))
            return P()
        self.patch("subprocess", type("S", (), {"Popen": staticmethod(popen), "DEVNULL": -3, "STDOUT": -2}))
        cfg = dict(self.cfg(), name="FL", env={})
        cel.launch(cfg, ["fl.exe"], self.tmp, "fl")
        cel.launch(cfg, ["setup.exe"], self.tmp, "setup", wrap=False)
        cfg["options"]["keepShapes"] = True
        cel.launch(cfg, ["fl.exe"], self.tmp, "fl")
        self.assertEqual(seen[0].split()[0], "/c/noshape.so")
        self.assertNotEqual((seen[1] or "").split()[:1], ["/c/noshape.so"])
        self.assertNotEqual((seen[2] or "").split()[:1], ["/c/noshape.so"])
        # The adapter shim goes with every Wine command, installers too.
        self.patch("net_lib", lambda cfg, src=None: "/c/netshim.so")
        seen.clear()
        cfg["options"]["keepShapes"] = False
        cel.launch(cfg, ["fl.exe"], self.tmp, "fl", env_extra={"LD_PRELOAD": "/x/mine.so"})
        cel.launch(cfg, ["setup.exe"], self.tmp, "setup", wrap=False)
        self.assertEqual(seen[0].split(), ["/c/noshape.so", "/c/netshim.so", "/x/mine.so"])
        self.assertEqual(seen[1].split(), ["/c/netshim.so"])


class NetShim(Patched):
    """Wine sees only the computer's own network adapters."""

    def test_builds_and_hides_virtual_interfaces(self):
        cc = cel.which("cc") or cel.which("gcc")
        if not cc:
            self.skipTest("no C compiler")
        self.patch("net_lib", REAL_NET_LIB)
        out = cel.net_lib({"id": "fl", "options": {}})
        self.assertTrue(out and os.path.isfile(out))
        src = os.path.join(self.tmp, "t.c")
        with open(src, "w") as f:
            f.write(NET_PROBE)
        exe = os.path.join(self.tmp, "t")
        subprocess.run([cc, "-o", exe, src], check=True)
        plain = subprocess.run([exe], capture_output=True, text=True, check=True).stdout.split()
        shown = subprocess.run([exe], capture_output=True, text=True, check=True,
                               env=dict(os.environ, LD_PRELOAD=out)).stdout.split()
        self.assertIn("lo", shown)
        for n in set(plain[1::2]):
            self.assertEqual(n in shown, not n.startswith(cel.VIRTUAL_IFACES), n)
        self.assertIsNone(cel.net_lib({"id": "fl", "options": {"keepAdapters": True}}))

    def test_what_wine_sees(self):
        net = os.path.join(self.tmp, "net")
        for n in ("lo", "enp42s0", "docker0", "br-0e1af083ac0c", "vethf54b85f", "wlan0", "tun0"):
            os.makedirs(os.path.join(net, n))
        self.assertEqual(cel.wine_adapters(net), ["enp42s0", "lo", "wlan0"])

    def test_preloads_are_joined_once(self):
        self.assertEqual(cel.preload_join("/a.so", "/b.so /a.so", ""), "/a.so /b.so")

    def test_a_prefix_started_before_the_shim_is_known(self):
        proc = os.path.join(self.tmp, "proc")
        for pid, env in ((5, b"HOME=/h\0LD_PRELOAD=/c/netshim.so /c/noshape.so\0"), (6, b"HOME=/h\0")):
            os.makedirs(os.path.join(proc, str(pid)))
            with open(os.path.join(proc, str(pid), "environ"), "wb") as f:
                f.write(env)
        procs = [{"pid": 5, "name": "winedevice.exe", "system": True}]
        self.patch("wine_processes", lambda cfg, apps_only=False: procs)
        self.assertFalse(cel.prefix_lacks_shim({"id": "x"}, "/c/netshim.so", proc=proc))
        procs.append({"pid": 6, "name": "services.exe", "system": True})
        self.assertTrue(cel.prefix_lacks_shim({"id": "x"}, "/c/netshim.so", proc=proc))
        self.assertFalse(cel.prefix_lacks_shim({"id": "x"}, None, proc=proc))

    def test_drive_c_gets_a_serial_of_its_own_once(self):
        pre = os.path.join(self.tmp, "prefix")
        os.makedirs(os.path.join(pre, "drive_c"))
        cfg = {"id": "fl", "created": 1, "prefix": pre}
        self.assertTrue(cel.stable_serial(cfg))
        path = os.path.join(pre, "drive_c", ".windows-serial")
        with open(path) as f:
            first = f.read()
        self.assertRegex(first, r"^[0-9A-F]{1,8}\n$")
        self.assertFalse(cel.stable_serial(cfg))
        with open(path) as f:
            self.assertEqual(f.read(), first)


class VirtualDesktop(Patched):
    def test_old_auto_means_off(self):
        self.patch("CELLARS", self.tmp)
        d = cel.cellar_dir("vd")
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "cellar.json"), "w") as f:
            json.dump({"options": {"virtualDesktop": "auto"}}, f)
        self.assertEqual(cel.load_cellar("vd")["options"]["virtualDesktop"], "")


class Errors(Patched):
    def run_main(self, exc):
        def boom(_a):
            raise exc
        self.patch("COMMANDS", {"boom": boom})
        out = []
        self.patch("emit", out.append)
        signal_was = signal.getsignal(signal.SIGTERM)
        try:
            self.assertEqual(cel.main(["boom"]), 1)
        finally:
            signal.signal(signal.SIGTERM, signal_was)
        return out[-1]

    def test_null_byte_says_so_and_where(self):
        res = self.run_main(ValueError("embedded null byte"))
        self.assertEqual(res["error"], "A path or setting of this program holds a hidden character")
        self.assertRegex(res["detail"], r"\(line \d+, in call\)")

    def test_other_errors_say_where(self):
        res = self.run_main(KeyError("x"))
        self.assertEqual(res["error"], "Something went wrong")
        self.assertRegex(res["detail"], r"^KeyError: 'x' \(line \d+, in call\)$")

    def test_no_nul(self):
        self.assertEqual(cel.no_nul("a\0b"), "a")
        self.assertEqual(cel.clean_cmd(["x\0", 3]), ["x", "3"])
        self.assertEqual(cel.clean_env({"A": "1", "B": "2\0"}), {"A": "1"})


class Winetricks(Patched):
    LOG = """Executing cd /usr/bin
Executing mkdir -p /home/sxm/.cache/winetricks/tahoma
Downloading https://example.org/IELPKTH.CAB to /home/sxm/.cache/winetricks/tahoma
   150K .......... .......... .......... .......... .......... 49%  359K 1s
"""

    def test_what_it_is_doing(self):
        self.assertEqual(cel.winetricks_step(self.LOG), "Downloading")
        self.assertEqual(cel.winetricks_percent(self.LOG), 49)
        more = self.LOG + "Executing cabextract -q -d /p/c:/windows/temp /c/IELPKTH.CAB\n"
        self.assertEqual(cel.winetricks_step(more), "Unpacking")
        more += "Executing wine regedit /S /p/x.reg\n"
        self.assertEqual(cel.winetricks_step(more), "Running its installer")
        more += "warning: Running /usr/bin/wineserver -w. This will hang until all wine processes in prefix=/p terminate\n"
        self.assertEqual(cel.winetricks_step(more), "Waiting for Wine to finish")
        self.assertEqual(cel.winetricks_step("Executing cd /usr/bin\n"), "")

    def test_refuses_while_a_program_runs(self):
        # winetricks waits for every Wine program in the prefix: a hung one
        # would keep the install going forever.
        self.patch("which", lambda name: "/usr/bin/" + name)
        self.patch("wine_processes", lambda cfg, apps_only=False: [
            {"pid": 1, "name": "FL64.exe", "system": False}, {"pid": 2, "name": "FL64.exe", "system": False}])
        with self.assertRaises(cel.Fail) as e:
            cel.winetricks({"id": "x", "prefix": self.tmp}, "tahoma")
        self.assertEqual(e.exception.message, "Close the programs running in this cellar first")
        self.assertEqual(e.exception.extra["busy"], ["FL64.exe"])


class Windows(Patched):
    def test_a_wine_window_is_known_by_its_class(self):
        procs = [{"pid": 10, "name": "FL64.exe", "system": False}]
        self.assertTrue(cel.mark_windows(procs, {99, "class:fl64.exe"})[0]["window"])
        self.assertFalse(cel.mark_windows(procs, {99, "class:kitty"})[0]["window"])

    def test_a_windowless_earlier_run_is_stopped_before_a_new_one(self):
        p = subprocess.Popen(["sleep", "30"])
        try:
            self.patch("window_pids", lambda: {"class:kitty"})
            self.patch("wine_processes", lambda cfg, apps_only=False: [
                {"pid": p.pid, "name": "FL64.exe", "system": False}])
            self.patch("proc_age", lambda pid: 45)
            self.assertEqual(cel.stop_stuck({"id": "x"}, "fl64.exe"), ([p.pid], []))
            self.assertIsNotNone(p.wait(timeout=5))
            # One with a window is left alone, so is a young one.
            self.patch("window_pids", lambda: {"class:fl64.exe"})
            self.assertEqual(cel.stop_stuck({"id": "x"}, "FL64.exe"), ([], []))
        finally:
            p.kill()
            p.wait()

    def test_a_closing_run_gets_time_to_save_instead_of_being_stopped(self):
        self.patch("CACHE_DIR", self.tmp)
        # FL Studio writes its settings and unlock on the way out: a run
        # that had a window and lost it is waited for, not killed.
        p = subprocess.Popen(["sleep", "0.6"])
        try:
            self.patch("window_pids", lambda: {"class:kitty"})
            self.patch("wine_processes", lambda cfg, apps_only=False: [
                {"pid": p.pid, "name": "FL64.exe", "system": False}])
            self.patch("proc_age", lambda pid: 600)
            self.patch("step", lambda *a, **k: None)
            cfg = {"id": "closing"}
            self.assertTrue(cel.mark_shown(cfg, [p.pid]))
            self.assertFalse(cel.mark_shown(cfg, [p.pid]))
            self.assertTrue(cel.was_shown(cfg, p.pid))
            reaped = []

            def sleep(t):
                if p.poll() is not None:
                    reaped.append(1)
                time.sleep(t)
            stopped, waited = cel.stop_stuck(cfg, "fl64.exe", sleep=sleep)
            self.assertEqual(stopped, [])
            self.assertEqual(waited, [p.pid])
            self.assertEqual(p.returncode, 0)  # quit on its own, no signal
        finally:
            if p.poll() is None:
                p.kill()
            p.wait()

    def test_a_closing_run_that_hangs_is_stopped_after_the_wait(self):
        self.patch("CACHE_DIR", self.tmp)
        p = subprocess.Popen(["sleep", "30"])
        try:
            self.patch("window_pids", lambda: {"class:kitty"})
            self.patch("wine_processes", lambda cfg, apps_only=False: [
                {"pid": p.pid, "name": "FL64.exe", "system": False}])
            self.patch("proc_age", lambda pid: 600)
            self.patch("step", lambda *a, **k: None)
            cfg = {"id": "hangs"}
            cel.mark_shown(cfg, [p.pid])
            stopped, waited = cel.stop_stuck(cfg, "fl64.exe", closing_wait=0.5)
            self.assertEqual((stopped, waited), ([p.pid], []))
            self.assertIsNotNone(p.wait(timeout=5))
        finally:
            p.kill()
            p.wait()

    def test_a_reused_pid_is_not_taken_for_a_closing_run(self):
        self.patch("CACHE_DIR", self.tmp)
        cfg = {"id": "reuse"}
        cel.mark_shown(cfg, [os.getpid()])
        cel.write_json(cel.shown_file(cfg), {str(os.getpid()): 1})
        self.assertFalse(cel.was_shown(cfg, os.getpid()))

    def test_which_runs_have_a_window(self):
        clients = [{"pid": 5, "class": "fl64.exe"}, {"pid": 9, "class": "kitty"}]
        self.assertEqual(cel.shown_pids(clients, {5, 6}, "fl64.exe"), [5])
        self.assertEqual(cel.shown_pids([{"pid": 77, "class": "FL64.exe"}], {6}, "fl64.exe"), [6])
        self.assertEqual(cel.shown_pids([{"pid": 77, "class": "fl64.exe"}], {6, 7}, "fl64.exe"), [])
        self.assertEqual(cel.shown_pids(None, {6}, "fl64.exe"), [])

    def test_nothing_is_stopped_without_the_window_list(self):
        self.patch("window_pids", lambda: None)
        self.assertEqual(cel.stop_stuck({"id": "x"}, "FL64.exe"), ([], []))


class LicenseTrail(Patched):
    """What FL Studio's unlock rests on is logged at start and quit, by
    counts and short fingerprints only: never what the values hold."""

    def setUp(self):
        super().setUp()
        self.patch("CACHE_DIR", self.tmp)
        self.patch("LOGS", os.path.join(self.tmp, "logs"))
        self.prefix = os.path.join(self.tmp, "prefix")
        os.makedirs(os.path.join(self.prefix, "dosdevices"))
        for d in ("c:", "z:", "d:", "com1"):
            os.makedirs(os.path.join(self.prefix, "dosdevices", d))
        self.net = os.path.join(self.tmp, "net")
        for n, a in (("lo", "00:00:00:00:00:00"), ("wlan0", "aa:bb:cc:dd:ee:01")):
            os.makedirs(os.path.join(self.net, n))
            with open(os.path.join(self.net, n, "address"), "w") as f:
                f.write(a + "\n")
        self.secret = "SECRET-LICENSE-DATA-1234"
        self.write_user(self.secret)
        with open(os.path.join(self.prefix, "system.reg"), "w") as f:
            f.write('WINE REGISTRY Version 2\n\n[Software\\\\Microsoft\\\\Cryptography] 1\n'
                    '"MachineGuid"="0f0e0d0c-aaaa-bbbb-cccc-000011112222"\n')
        self.cfg = {"id": "fl", "prefix": self.prefix}

    def write_user(self, data):
        with open(os.path.join(self.prefix, "user.reg"), "w") as f:
            f.write('WINE REGISTRY Version 2\n\n'
                    '[Software\\\\Image-Line\\\\Registrations] 1\n"FL Studio"="%s"\n\n'
                    '[Software\\\\Image-Line\\\\FL Studio 21\\\\General] 1\n"a"="1"\n"b"="2"\n' % data)

    def test_image_line_files_by_name_and_size_only(self):
        cfg = {"id": "fl", "prefix": self.prefix, "options": {}}
        roam = os.path.join(self.prefix, "drive_c", "users", "enes", "AppData", "Roaming", "Image-Line")
        os.makedirs(os.path.join(roam, "FL Studio", "Cache"))
        with open(os.path.join(roam, "FL Studio", "account.dat"), "w") as f:
            f.write("SeCrEt")
        with open(os.path.join(roam, "FL Studio", "Cache", "x.bin"), "w") as f:
            f.write("changes all the time")
        files = cel.license_files(cfg)
        self.assertEqual(files, [("users/enes/appdata/roaming/image-line/fl studio/account.dat", 6)])
        before = cel.license_log(cfg, "açılış")
        self.assertIn("dosya 1 #", before)
        with open(os.path.join(roam, "license.bin"), "w") as f:
            f.write("x")
        after = cel.license_log(cfg, "giriş bağlantısı geldi")
        self.assertIn("değişti: dosya, dosya izi", after)
        with open(os.path.join(self.tmp, "logs", "lisans-fl.log")) as f:
            self.assertNotIn("SeCrEt", f.read())

    def test_the_state_counts_and_fingerprints_without_the_values(self):
        st = cel.license_state(self.cfg, net=self.net)
        self.assertEqual((st["reg"], st["settings"], st["net"], st["drives"]), (1, 2, "wlan0", "c:,d:,z:"))
        self.assertNotIn(self.secret, json.dumps(st))
        self.assertNotIn("0f0e0d0c", json.dumps(st))

    def test_the_log_says_what_changed_and_never_the_license(self):
        orig = cel.license_state
        self.patch("license_state", lambda cfg: orig(cfg, net=self.net))
        first = cel.license_log(self.cfg, "açılış")
        self.assertNotIn("değişti", first)
        self.write_user("OTHER-DATA")
        line = cel.license_log(self.cfg, "kapanış")
        self.assertIn("değişti: kayıt izi", line)
        with open(os.path.join(cel.LOGS, "lisans-fl.log"), encoding="utf-8") as f:
            text = f.read()
        self.assertNotIn(self.secret, text)
        self.assertNotIn("OTHER-DATA", text)
        rows = cel.license_lines(self.cfg)
        self.assertEqual(len([r for r in rows if r.startswith("- ")]), 2)

    def test_while_running_only_changes_are_noted(self):
        orig = cel.license_state
        self.patch("license_state", lambda cfg: orig(cfg, net=self.net))
        self.assertIsNotNone(cel.license_watch(self.cfg))
        self.assertIsNone(cel.license_watch(self.cfg))
        self.write_user("SIGNED-IN-DATA")
        self.assertIn("çalışırken", cel.license_watch(self.cfg))

    def test_only_fl_studio_is_followed(self):
        self.assertTrue(cel.is_fl("FL64.exe"))
        self.assertTrue(cel.is_fl("fl.exe"))
        self.assertFalse(cel.is_fl("flstudio-setup.exe"))


class PendingEdits(Patched):
    """Wine running: an edit is in its memory, the hive file gets it later."""

    def setUp(self):
        super().setUp()
        self.patch("CACHE_DIR", os.path.join(self.tmp, "cache"))
        self.prefix = os.path.join(self.tmp, "prefix")
        os.makedirs(self.prefix)
        self.user = os.path.join(self.prefix, "user.reg")
        with open(self.user, "w") as f:
            f.write(HIVE)
        os.utime(self.user, (1000, 1000))
        self.cfg = {"id": "fl", "prefix": self.prefix}

    def values(self, key):
        _, _, hive, inner = cel._hive_for(self.cfg, key)
        k = hive.get(inner)
        return {n: d for n, t, d in k[1].values()} if k else None

    def test_an_edit_shows_before_wine_writes_it(self):
        key = "HKEY_CURRENT_USER\\Software\\Image-Line\\FL Studio 21"
        cel.record_pending(self.cfg, [{"key": key, "delete": False, "values": [
            {"name": "Num", "type": "REG_DWORD", "data": 7}, {"name": "Plain", "delete": True},
            {"name": "New", "type": "REG_SZ", "data": "x"}]}])
        v = self.values(key)
        self.assertEqual(v["Num"], 7)
        self.assertEqual(v["New"], "x")
        self.assertNotIn("Plain", v)
        cel.record_pending(self.cfg, [{"key": "HKEY_CURRENT_USER\\Software\\Image-Line", "delete": True, "values": []}])
        self.assertIsNone(self.values(key))
        _, _, hive, _ = cel._hive_for(self.cfg, "HKEY_CURRENT_USER\\Software")
        self.assertEqual(hive.subkeys("Software"), ["Wine"])
        # Another hive is untouched.
        self.assertIsNone(cel._hive_for(self.cfg, "HKEY_LOCAL_MACHINE\\Software")[2].get("Software\\Image-Line"))

    def test_once_wine_wrote_the_file_it_is_read_from_there(self):
        key = "HKEY_CURRENT_USER\\Control Panel\\Desktop"
        cel.record_pending(self.cfg, [{"key": key, "delete": False, "values": [
            {"name": "LogPixels", "type": "REG_DWORD", "data": 144}]}])
        self.assertEqual(self.values(key)["LogPixels"], 144)
        os.utime(self.user, None)
        self.assertEqual(self.values(key)["LogPixels"], 120)


@unittest.skipUnless(os.environ.get("SXM_WINE_TESTS") == "1" and shutil.which("wine"), "set SXM_WINE_TESTS=1 with Wine")
class RealWine(unittest.TestCase):
    def test_registry_round_trip(self):
        tmp = tempfile.mkdtemp()
        env = dict(os.environ, SXM_CELLAR_HOME=os.path.join(tmp, "h"), SXM_CELLAR_CACHE=os.path.join(tmp, "c"),
                   SXM_CELLAR_APPS=os.path.join(tmp, "a"))

        def cli(*args):
            p = subprocess.run([sys.executable, SCRIPT] + list(args), env=env, capture_output=True, text=True,
                               timeout=900)
            return json.loads(p.stdout.splitlines()[-1])
        try:
            self.assertTrue(cli("create", json.dumps({"name": "T", "template": "empty"})).get("ok"))
            key = "HKCU\\Software\\SxmTest"
            for name, t, data in (("s", "REG_SZ", 'ğ "x"'), ("d", "REG_DWORD", 7), ("m", "REG_MULTI_SZ", ["a", "b"])):
                self.assertTrue(cli("reg-set", json.dumps({"cellar": "t", "key": key, "name": name, "type": t,
                                                           "data": data})).get("ok"))
            vals = {v["name"]: v["data"] for v in cli("reg-children", json.dumps({"cellar": "t", "key": key}))["values"]}
            self.assertEqual(vals, {"s": 'ğ "x"', "d": 7, "m": ["a", "b"]})
        finally:
            shutil.rmtree(tmp)


if __name__ == "__main__":
    unittest.main(verbosity=1)
