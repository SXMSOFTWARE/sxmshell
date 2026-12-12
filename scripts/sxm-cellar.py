#!/usr/bin/env python3
"""SxMcellar: Wine prefixes ("cellars") for SxMshell.

Every command prints JSON lines on stdout. Long commands print progress
lines first ({"step": "..."}); the last line is the result: {"ok": true,
...} or {"error": "<message>", "detail": "..."} (exit code 1). The shell's
Cellar service runs one command per request; the same commands work from a
terminal:

    sxm-cellar list
    sxm-cellar run CELLAR PROGRAM [ARGS...]     (a program id or a file)
    sxm-cellar CMD '{"cellar": "fl-studio", ...}'

Commands (arguments as one JSON object):
    list, runners, info{cellar}, size{cellar}
    create{name, template, runner, winver, dpi, fonts, asio}
    delete{cellar}, rename{cellar, name}, clone{cellar, name}, adopt{path, name}
    programs{cellar}, add-program{cellar, path, name}, set-program{cellar,
        program, name, args, env, pinned, hidden}, launcher{cellar, program, on}
    run{cellar, target, args}, tool{cellar, tool}, install{cellar, file}
    ps{cellar}, kill{cellar, pid?}, log{cellar, label, exe?}
    settings{cellar}, set{cellar, key, value}
    components{cellar}, component{cellar, verb}
    reg-children{cellar, key}, reg-search{cellar, query}, reg-set{cellar, key,
        name, type, data}, reg-delete{cellar, key, name?}, reg-add-key{cellar,
        key}, reg-preview{cellar, file}, reg-import{cellar, file},
        reg-export{cellar, key, file}, program-keys{cellar, program}
    snapshots{cellar}, snapshot{cellar, label}, snapshot-diff{cellar, id},
        snapshot-restore{cellar, id}, snapshot-delete{cellar, id},
        backup{cellar}, backup-restore{cellar, id}
    mounts{cellar}, mount{cellar, letter, path}, unmount{cellar, letter}
    runner-releases{source}, runner-install{source, tag}
    diagnose{cellar}: windows, screens, sound and the last log as text
    watch-blank{cellar, exe}: hides a running program's empty untitled windows

Python 3 standard library only. Wine is run with WINEPREFIX set to the
cellar; nothing touches ~/.wine.
"""

import hashlib
import json
import os
import pickle
import re
import shutil
import signal
import socket
import struct
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
import urllib.request

HOME = os.path.expanduser("~")
DATA = os.environ.get("XDG_DATA_HOME") or os.path.join(HOME, ".local", "share")
CACHE = os.environ.get("XDG_CACHE_HOME") or os.path.join(HOME, ".cache")
ROOT = os.environ.get("SXM_CELLAR_HOME") or os.path.join(DATA, "sxmshell", "cellar")
CELLARS = os.path.join(ROOT, "cellars")
RUNNERS = os.path.join(ROOT, "runners")
BACKUPS = os.path.join(ROOT, "backups")
CACHE_DIR = os.path.join(os.environ.get("SXM_CELLAR_CACHE") or os.path.join(CACHE, "sxmshell"), "cellar")
LOGS = os.path.join(CACHE_DIR, "logs")
ICONS = os.path.join(CACHE_DIR, "icons")
APPS = os.environ.get("SXM_CELLAR_APPS") or os.path.join(DATA, "applications")

WINVERS = ["win11", "win10", "win81", "win8", "win7", "winxp"]
DEBUG_LEVELS = {"quiet": "-all", "normal": "fixme-all", "verbose": "warn+all"}


class Fail(Exception):
    """A message for the user (English; the shell translates it)."""

    def __init__(self, message, detail="", **extra):
        super().__init__(message)
        self.message = message
        self.detail = detail
        self.extra = extra


_out_lock = threading.Lock()


def emit(obj):
    with _out_lock:
        sys.stdout.write(json.dumps(obj, ensure_ascii=False) + "\n")
        sys.stdout.flush()


def step(text, **extra):
    d = {"step": text}
    d.update(extra)
    emit(d)


# ===================================================================== utils

def slug(text, fallback="cellar"):
    s = re.sub(r"[^a-z0-9]+", "-", text.lower().translate(str.maketrans("çğıöşüâîû", "cgiosuaiu"))).strip("-")
    return s[:40] or fallback


def no_nul(text):
    """A string up to its first NUL, the way Windows reads it. A NUL left
    in a path or an argument stops Python from starting the program
    ("embedded null byte")."""
    return text.split("\0", 1)[0] if isinstance(text, str) else text


def clean_cmd(cmd):
    return [no_nul(str(c)) for c in cmd]


def clean_env(env):
    return {k: v for k, v in env.items() if "\0" not in k and "\0" not in str(v) and k}


def short_hash(text):
    return hashlib.sha1(text.encode("utf-8", "replace")).hexdigest()[:8]


def read_json(path, default=None):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def write_json(path, obj):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False, indent=2)
        f.write("\n")
    os.replace(tmp, path)


def dir_size(path):
    total = 0
    for dirpath, dirnames, filenames in os.walk(path):
        for n in filenames:
            p = os.path.join(dirpath, n)
            try:
                if not os.path.islink(p):
                    total += os.lstat(p).st_size
            except OSError:
                pass
    return total


def which(name):
    return shutil.which(name)


# ============================================================ registry hives

# Value types, by number.
REG_NONE, REG_SZ, REG_EXPAND_SZ, REG_BINARY, REG_DWORD = 0, 1, 2, 3, 4
REG_MULTI_SZ, REG_QWORD = 7, 11
TYPE_NAMES = {0: "REG_NONE", 1: "REG_SZ", 2: "REG_EXPAND_SZ", 3: "REG_BINARY", 4: "REG_DWORD",
              5: "REG_DWORD_BIG_ENDIAN", 6: "REG_LINK", 7: "REG_MULTI_SZ", 8: "REG_RESOURCE_LIST",
              9: "REG_FULL_RESOURCE_DESCRIPTOR", 10: "REG_RESOURCE_REQUIREMENTS_LIST", 11: "REG_QWORD"}
TYPE_BY_NAME = {v: k for k, v in TYPE_NAMES.items()}

_SIMPLE_ESC = {"a": "\a", "b": "\b", "t": "\t", "n": "\n", "v": "\v", "f": "\f", "r": "\r", "e": "\x1b"}
_HEX = "0123456789abcdefABCDEF"


def wine_unescape(s):
    """A string as Wine's registry files write it (server/unicode.c
    dump_strW): \\xHHHH for non-ASCII, \\a..\\r, octal for other controls."""
    if "\\" not in s:
        return s
    out = []
    i, n = 0, len(s)
    while i < n:
        c = s[i]
        if c != "\\" or i + 1 >= n:
            out.append(c)
            i += 1
            continue
        d = s[i + 1]
        if d == "x":
            j = i + 2
            while j < n and j < i + 6 and s[j] in _HEX:
                j += 1
            if j > i + 2:
                out.append(chr(int(s[i + 2:j], 16)))
                i = j
                continue
            out.append("x")
            i += 2
        elif d in "01234567":
            j = i + 1
            while j < n and j < i + 4 and s[j] in "01234567":
                j += 1
            out.append(chr(int(s[i + 1:j], 8)))
            i = j
        elif d in _SIMPLE_ESC:
            out.append(_SIMPLE_ESC[d])
            i += 2
        else:
            out.append(d)
            i += 2
    return "".join(out)


def _read_quoted(s, i):
    """s[i] is '"'. Returns (raw inner text, index after the closing quote)."""
    j = i + 1
    n = len(s)
    while j < n:
        if s[j] == "\\":
            j += 2
            continue
        if s[j] == '"':
            return s[i + 1:j], j + 1
        j += 1
    raise ValueError("unterminated string")


def _hex_bytes(text):
    text = text.replace("\\", "").replace(" ", "").replace("\t", "").strip().rstrip(",")
    if not text:
        return b""
    return bytes(int(x, 16) for x in text.split(",") if x)


def decode_value(vtype, raw):
    """Bytes or text from a hive -> JSON-friendly data for the type."""
    if isinstance(raw, str):
        if vtype == REG_MULTI_SZ:
            parts = raw.split("\0")
            while parts and parts[-1] == "":
                parts.pop()
            return parts
        if vtype in (REG_SZ, REG_EXPAND_SZ):
            # Windows reads a string up to its first NUL; installers often
            # write one or two extra, which Wine keeps as \0.
            return raw.split("\0")[0]
        return raw
    if vtype in (REG_SZ, REG_EXPAND_SZ):
        return raw.decode("utf-16-le", "replace").split("\0")[0]
    if vtype == REG_MULTI_SZ:
        parts = raw.decode("utf-16-le", "replace").split("\0")
        while parts and parts[-1] == "":
            parts.pop()
        return parts
    if vtype == REG_DWORD and len(raw) == 4:
        return struct.unpack("<I", raw)[0]
    if vtype == REG_QWORD and len(raw) == 8:
        return struct.unpack("<Q", raw)[0]
    return " ".join("%02x" % b for b in raw)


def parse_value_text(rest, escape=wine_unescape):
    """The part after '=' of a value line -> (type, data)."""
    if rest.startswith('"'):
        inner, _ = _read_quoted(rest, 0)
        return REG_SZ, escape(inner)
    m = re.match(r"str\((\d+)\):", rest)
    if m:
        t = int(m.group(1))
        inner, _ = _read_quoted(rest, m.end())
        return t, decode_value(t, escape(inner))
    if rest.startswith("dword:"):
        return REG_DWORD, int(rest[6:].strip() or "0", 16)
    m = re.match(r"hex(?:\(([0-9a-fA-F]+)\))?:", rest)
    if m:
        t = int(m.group(1), 16) if m.group(1) else REG_BINARY
        return t, decode_value(t, _hex_bytes(rest[m.end():]))
    raise ValueError("unknown value: " + rest[:40])


def _logical_lines(text):
    """Join lines continued with a trailing backslash (hex data)."""
    buf = None
    for line in text.splitlines():
        if buf is not None:
            buf += line.lstrip()
        else:
            buf = line
        if buf.endswith("\\") and re.search(r"=\s*hex", buf):
            buf = buf[:-1]
            continue
        yield buf
        buf = None
    if buf is not None:
        yield buf


class Hive:
    """One registry file. keys: lower path -> [path, {lower name: (name, type, data)}]."""

    def __init__(self):
        self.keys = {}
        self.children = {}

    def key(self, path, create=True):
        low = path.lower()
        k = self.keys.get(low)
        if k is None and create:
            k = self.keys[low] = [path, {}]
            # Every parent exists too, with this one as a child.
            parts = path.split("\\")
            for i in range(len(parts)):
                parent = "\\".join(parts[:i]).lower()
                child = parts[i]
                self.children.setdefault(parent, {})[child.lower()] = child
                sub = "\\".join(parts[:i + 1])
                if sub.lower() not in self.keys:
                    self.keys[sub.lower()] = [sub, {}]
        return k

    def get(self, path):
        return self.keys.get(path.lower())

    def subkeys(self, path):
        return sorted(self.children.get(path.lower(), {}).values(), key=str.lower)

    def value(self, path, name):
        k = self.get(path)
        if not k:
            return None
        v = k[1].get(name.lower())
        return v[2] if v else None

    def remove(self, path):
        """Drop a key and everything under it."""
        low = path.lower()
        for k in [k for k in self.keys if k == low or k.startswith(low + "\\")]:
            del self.keys[k]
            self.children.pop(k, None)
        parent, _, child = low.rpartition("\\")
        self.children.get(parent, {}).pop(child, None)


def parse_hive(text):
    """A Wine registry file (system.reg, user.reg, userdef.reg)."""
    h = Hive()
    cur = None
    for line in _logical_lines(text):
        if not line or line.startswith(";") or line.startswith("#") or line.startswith("WINE REGISTRY"):
            continue
        if line.startswith("["):
            # [path] timestamp; ']' inside the name is escaped.
            j = 1
            while j < len(line):
                if line[j] == "\\":
                    j += 2
                    continue
                if line[j] == "]":
                    break
                j += 1
            path = wine_unescape(line[1:j])
            cur = h.key(path)
            continue
        if cur is None:
            continue
        try:
            if line.startswith("@="):
                name, rest = "", line[2:]
            elif line.startswith('"'):
                inner, j = _read_quoted(line, 0)
                if j >= len(line) or line[j] != "=":
                    continue
                name, rest = wine_unescape(inner), line[j + 1:]
            else:
                continue
            t, data = parse_value_text(rest)
        except (ValueError, IndexError):
            continue
        cur[1][name.lower()] = (name, t, data)
    return h


def load_hive(path):
    """Parsed hive, cached on disk by size and modification time."""
    try:
        st = os.stat(path)
    except OSError:
        return Hive()
    tag = "%s:%d:%d" % (path, st.st_size, st.st_mtime_ns)
    cache = os.path.join(CACHE_DIR, "hives", short_hash(path) + ".pickle")
    try:
        with open(cache, "rb") as f:
            saved_tag, hive = pickle.load(f)
        if saved_tag == tag:
            return hive
    except Exception:  # noqa: BLE001 - a broken cache is just rebuilt
        pass
    with open(path, encoding="utf-8", errors="replace") as f:
        hive = parse_hive(f.read())
    try:
        os.makedirs(os.path.dirname(cache), exist_ok=True)
        with open(cache + ".tmp", "wb") as f:
            pickle.dump((tag, hive), f, protocol=pickle.HIGHEST_PROTOCOL)
        os.replace(cache + ".tmp", cache)
    except Exception:  # noqa: BLE001 - the cache is only a speed-up
        pass
    return hive


# Root keys as the user sees them -> (hive file, path inside it).
ROOTS = {
    "HKEY_LOCAL_MACHINE": ("system.reg", ""),
    "HKEY_CURRENT_USER": ("user.reg", ""),
    "HKEY_CLASSES_ROOT": ("system.reg", "Software\\Classes"),
    "HKEY_USERS\\.DEFAULT": ("userdef.reg", ""),
}
ROOT_ALIASES = {"HKLM": "HKEY_LOCAL_MACHINE", "HKCU": "HKEY_CURRENT_USER", "HKCR": "HKEY_CLASSES_ROOT",
                "HKU\\.DEFAULT": "HKEY_USERS\\.DEFAULT"}


def split_key(full):
    """'HKEY_CURRENT_USER\\Software\\Wine' -> ('HKEY_CURRENT_USER', 'Software\\Wine')."""
    full = full.strip().strip("\\")
    up = full.upper()
    for alias, name in ROOT_ALIASES.items():
        if up == alias or up.startswith(alias + "\\"):
            full = name + full[len(alias):]
            up = full.upper()
            break
    for root in sorted(ROOTS, key=len, reverse=True):
        if up == root or up.startswith(root + "\\"):
            return root, full[len(root) + 1:]
    raise Fail("Unknown registry root", full.split("\\")[0])


def canon_key(full):
    """The key with its full root name, as regedit and the hives want it."""
    root, sub = split_key(full)
    return root + ("\\" + sub if sub else "")


def hive_path(prefix, root, sub):
    fname, base = ROOTS[root]
    inner = base + ("\\" + sub if sub and base else sub)
    return os.path.join(prefix, fname), inner


def present_values(vals):
    out = []
    for name, t, data in sorted(vals.values(), key=lambda v: (v[0] != "", v[0].lower())):
        out.append({"name": name, "type": TYPE_NAMES.get(t, "REG_%d" % t), "data": data})
    return out


# ----------------------------------------------------------- .reg files

def decode_reg_file(raw):
    if raw.startswith(b"\xff\xfe") or raw.startswith(b"\xfe\xff"):
        return raw.decode("utf-16")
    if raw.startswith(b"\xef\xbb\xbf"):
        raw = raw[3:]
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return raw.decode("latin-1")


def _regedit_unescape(s):
    return re.sub(r"\\(.)", r"\1", s)


def parse_reg_file(text):
    """A .reg file (regedit format) -> list of {key, delete, values: [{name,
    type, data, delete}]}. Keys use full root names."""
    lines = list(_logical_lines(text.replace("\r\n", "\n")))
    if not lines or not (lines[0].strip().startswith("Windows Registry Editor") or lines[0].strip() == "REGEDIT4"):
        raise Fail("Not a registry file")
    out = []
    cur = None
    for line in lines[1:]:
        s = line.strip()
        if not s or s.startswith(";"):
            continue
        if s.startswith("[") and s.endswith("]"):
            name = s[1:-1]
            delete = name.startswith("-")
            if delete:
                name = name[1:]
            root, sub = split_key(name)
            cur = {"key": root + ("\\" + sub if sub else ""), "delete": delete, "values": []}
            out.append(cur)
            continue
        if cur is None or cur["delete"]:
            continue
        try:
            if s.startswith("@="):
                name, rest = "", s[2:]
            elif s.startswith('"'):
                inner, j = _read_quoted(s, 0)
                name, rest = _regedit_unescape(inner), s[j:].lstrip()
                if not rest.startswith("="):
                    continue
                rest = rest[1:].lstrip()
            else:
                continue
            if rest == "-":
                cur["values"].append({"name": name, "delete": True})
                continue
            t, data = parse_value_text(rest, escape=_regedit_unescape)
        except (ValueError, IndexError):
            continue
        cur["values"].append({"name": name, "type": TYPE_NAMES.get(t, "REG_%d" % t), "data": data, "delete": False})
    return out


def _reg_escape(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


def _hex_line(vtype, data):
    head = "hex:" if vtype == REG_BINARY else "hex(%x):" % vtype
    return head + ",".join("%02x" % b for b in data)


def encode_value(vtype, data):
    """JSON data for a type -> the text after '=' in a .reg file."""
    if vtype == REG_SZ:
        return '"%s"' % _reg_escape(str(data))
    if vtype == REG_DWORD:
        n = int(data, 0) if isinstance(data, str) else int(data)
        if not 0 <= n <= 0xFFFFFFFF:
            raise Fail("A DWORD is a number from 0 to 4294967295")
        return "dword:%08x" % n
    if vtype == REG_QWORD:
        n = int(data, 0) if isinstance(data, str) else int(data)
        if not 0 <= n <= 0xFFFFFFFFFFFFFFFF:
            raise Fail("A QWORD is a number from 0 to 18446744073709551615")
        return _hex_line(REG_QWORD, struct.pack("<Q", n))
    if vtype == REG_EXPAND_SZ:
        return _hex_line(REG_EXPAND_SZ, (str(data) + "\0").encode("utf-16-le"))
    if vtype == REG_MULTI_SZ:
        items = data if isinstance(data, list) else str(data).split("\n")
        return _hex_line(REG_MULTI_SZ, ("\0".join(items) + "\0\0").encode("utf-16-le"))
    # Binary and anything else: hex digits, spaces or commas between bytes.
    if isinstance(data, str):
        digits = re.sub(r"[\s,]", "", data)
        if len(digits) % 2 or re.search(r"[^0-9a-fA-F]", digits):
            raise Fail("Binary data is pairs of hex digits")
        raw = bytes.fromhex(digits)
    else:
        raw = bytes(data)
    return _hex_line(vtype, raw)


def build_reg(entries):
    """[{key, delete?, values: [{name, type, data, delete?}]}] -> .reg text."""
    lines = ["Windows Registry Editor Version 5.00", ""]
    for e in entries:
        if e.get("delete"):
            lines += ["[-%s]" % e["key"], ""]
            continue
        lines.append("[%s]" % e["key"])
        for v in e.get("values", []):
            name = "@" if v["name"] == "" else '"%s"' % _reg_escape(v["name"])
            if v.get("delete"):
                lines.append("%s=-" % name)
            else:
                t = TYPE_BY_NAME.get(v.get("type", "REG_SZ"), REG_SZ)
                lines.append("%s=%s" % (name, encode_value(t, v.get("data", ""))))
        lines.append("")
    return "\r\n".join(lines) + "\r\n"


# ================================================================ win paths

def resolve_ci(base, parts):
    """Follow path parts below base ignoring case, as Windows does."""
    cur = base
    for p in parts:
        if p in ("", "."):
            continue
        nxt = os.path.join(cur, p)
        if not os.path.exists(nxt):
            try:
                match = next((e for e in os.listdir(cur) if e.lower() == p.lower()), None)
            except OSError:
                match = None
            if match is None:
                return None
            nxt = os.path.join(cur, match)
        cur = nxt
    return cur


def expand_win_vars(path, prefix):
    user = os.environ.get("USER") or os.path.basename(HOME) or "user"
    repl = {
        "programfiles": "C:\\Program Files", "programfiles(x86)": "C:\\Program Files (x86)",
        "programw6432": "C:\\Program Files", "commonprogramfiles": "C:\\Program Files\\Common Files",
        "systemroot": "C:\\windows", "windir": "C:\\windows", "systemdrive": "C:",
        "programdata": "C:\\ProgramData", "allusersprofile": "C:\\ProgramData",
        "userprofile": "C:\\users\\" + user, "appdata": "C:\\users\\%s\\AppData\\Roaming" % user,
        "localappdata": "C:\\users\\%s\\AppData\\Local" % user, "public": "C:\\users\\Public",
    }
    return re.sub(r"%([^%]+)%", lambda m: repl.get(m.group(1).lower(), m.group(0)), path)


def to_unix(prefix, winpath):
    """'C:\\Program Files\\x.exe' -> the file in the prefix (None if missing)."""
    if not winpath:
        return None
    winpath = expand_win_vars(winpath.strip().strip('"'), prefix)
    if winpath.startswith("/"):
        return winpath if os.path.exists(winpath) else None
    m = re.match(r"^([A-Za-z]):[\\/]?(.*)$", winpath)
    if not m:
        return None
    drive = os.path.join(prefix, "dosdevices", m.group(1).lower() + ":")
    if not os.path.exists(drive):
        if m.group(1).lower() != "c":
            return None
        drive = os.path.join(prefix, "drive_c")
    base = os.path.realpath(drive)
    return resolve_ci(base, re.split(r"[\\/]+", m.group(2)))


def to_win(prefix, path):
    """A Linux path -> its name inside the prefix (C:\\... or Z:\\...)."""
    real = os.path.realpath(path)
    devices = os.path.join(prefix, "dosdevices")
    best = None
    try:
        for d in os.listdir(devices):
            if len(d) != 2 or d[1] != ":":
                continue
            target = os.path.realpath(os.path.join(devices, d))
            if real == target or real.startswith(target.rstrip("/") + "/"):
                if best is None or len(target) > len(best[1]):
                    best = (d, target)
    except OSError:
        pass
    if best is None:
        drive_c = os.path.realpath(os.path.join(prefix, "drive_c"))
        if real.startswith(drive_c + "/") or real == drive_c:
            best = ("c:", drive_c)
        else:
            return "Z:" + real.replace("/", "\\")
    rest = real[len(best[1]):].lstrip("/")
    return best[0].upper() + "\\" + rest.replace("/", "\\")


# ==================================================================== .lnk

def parse_lnk(data):
    """A Windows shortcut -> {target, args, workdir, icon, name}. Only what
    Wine's installers write: LinkInfo's local path, the string data."""
    if len(data) < 0x4C or struct.unpack_from("<I", data, 0)[0] != 0x4C:
        raise ValueError("not a shortcut")
    flags = struct.unpack_from("<I", data, 0x14)[0]
    pos = 0x4C
    out = {"target": "", "args": "", "workdir": "", "icon": "", "name": "", "relative": ""}
    if flags & 0x1:  # HasLinkTargetIDList
        size = struct.unpack_from("<H", data, pos)[0]
        pos += 2 + size
    if flags & 0x2:  # HasLinkInfo
        info_size, header = struct.unpack_from("<II", data, pos)
        li_flags = struct.unpack_from("<I", data, pos + 8)[0]
        if li_flags & 1:
            base_off = struct.unpack_from("<I", data, pos + 16)[0]
            suffix_off = struct.unpack_from("<I", data, pos + 24)[0]
            target = _cstr(data, pos + base_off)
            if header >= 0x24:
                ubase = struct.unpack_from("<I", data, pos + 28)[0]
                if ubase:
                    target = _wstr(data, pos + ubase)
            suffix = _cstr(data, pos + suffix_off) if suffix_off else ""
            out["target"] = target + suffix
        pos += info_size
    unicode = bool(flags & 0x80)
    for bit, key in ((0x4, "name"), (0x8, "relative"), (0x10, "workdir"), (0x20, "args"), (0x40, "icon")):
        if flags & bit:
            if pos + 2 > len(data):
                break
            count = struct.unpack_from("<H", data, pos)[0]
            pos += 2
            if unicode:
                out[key] = data[pos:pos + count * 2].decode("utf-16-le", "replace")
                pos += count * 2
            else:
                out[key] = data[pos:pos + count].decode("latin-1")
                pos += count
    for k in out:
        out[k] = no_nul(out[k])
    if not out["target"]:
        # No LinkInfo: the last drive path written in the file.
        found = re.findall(rb"[A-Za-z]:\\\\?(?:[^\x00\\]+\\)*[^\x00\\]+\.exe", data, re.I)
        if found:
            out["target"] = found[-1].decode("latin-1")
        else:
            for m in re.finditer(rb"((?:[A-Za-z]\x00:\x00\\\x00)(?:[^\x00]\x00)+)", data):
                out["target"] = no_nul(m.group(1).decode("utf-16-le", "replace"))
    return out


def _cstr(data, off):
    end = data.find(b"\0", off)
    return data[off:end if end >= 0 else len(data)].decode("latin-1")


def _wstr(data, off):
    end = off
    while end + 1 < len(data) and data[end:end + 2] != b"\0\0":
        end += 2
    return data[off:end].decode("utf-16-le", "replace")


# ================================================================ PE icons

def _pe_resources(data):
    """(resource section bytes, rva of the section start) or None."""
    if data[:2] != b"MZ":
        return None
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe:pe + 4] != b"PE\0\0":
        return None
    nsec = struct.unpack_from("<H", data, pe + 6)[0]
    opt_size = struct.unpack_from("<H", data, pe + 20)[0]
    opt = pe + 24
    magic = struct.unpack_from("<H", data, opt)[0]
    dd = opt + (96 if magic == 0x10B else 112)
    res_rva, res_size = struct.unpack_from("<II", data, dd + 2 * 8)
    if not res_rva:
        return None
    sec = opt + opt_size
    for i in range(nsec):
        s = sec + 40 * i
        vsize, vaddr, rsize, raddr = struct.unpack_from("<IIII", data, s + 8)
        if vaddr <= res_rva < vaddr + max(vsize, rsize):
            return raddr, vaddr, res_rva
    return None


def extract_icon(data):
    """The biggest icon in a PE file -> (bytes, 'png' or 'ico'), or None."""
    loc = _pe_resources(data)
    if not loc:
        return None
    raddr, vaddr, res_rva = loc
    base = raddr + (res_rva - vaddr)

    def rva_to_off(rva):
        return raddr + (rva - vaddr)

    def entries(off):
        named, ids = struct.unpack_from("<HH", data, off + 12)
        out = []
        for i in range(named + ids):
            name, target = struct.unpack_from("<II", data, off + 16 + 8 * i)
            out.append((name, target))
        return out

    def leaf(target):
        # Walk down (name -> language) to the first data entry.
        while target & 0x80000000:
            sub = entries(base + (target & 0x7FFFFFFF))
            if not sub:
                return None
            target = sub[0][1]
        rva, size = struct.unpack_from("<II", data, base + target)
        off = rva_to_off(rva)
        return data[off:off + size]

    types = {name: target for name, target in entries(base)}
    if 14 not in types or 3 not in types:
        return None
    icons = {}
    for name, target in entries(base + (types[3] & 0x7FFFFFFF)):
        if not name & 0x80000000:
            icons[name] = target
    groups = entries(base + (types[14] & 0x7FFFFFFF))
    if not groups:
        return None
    grp = leaf(groups[0][1])
    if not grp or len(grp) < 6:
        return None
    count = struct.unpack_from("<H", grp, 4)[0]
    best = None
    for i in range(count):
        w, h, colors, _r, planes, bits, size, nid = struct.unpack_from("<BBBBHHIH", grp, 6 + 14 * i)
        w = w or 256
        score = (w, bits)
        if nid in icons and (best is None or score > best[0]):
            best = (score, (w, h or 256, colors, planes, bits, nid))
    if best is None:
        return None
    w, h, colors, planes, bits, nid = best[1]
    img = leaf(icons[nid])
    if not img:
        return None
    if img[:8] == b"\x89PNG\r\n\x1a\n":
        return img, "png"
    ico = struct.pack("<HHH", 0, 1, 1) + struct.pack("<BBBBHHII", w % 256, h % 256, colors, 0, planes, bits, len(img), 22)
    return ico + img, "ico"


def icon_for(exe):
    """A cached picture of the program's icon, or ''."""
    if not exe or not os.path.isfile(exe):
        return ""
    try:
        st = os.stat(exe)
    except OSError:
        return ""
    key = short_hash("%s:%d:%d" % (exe, st.st_size, int(st.st_mtime)))
    for ext in ("png", "ico"):
        p = os.path.join(ICONS, key + "." + ext)
        if os.path.exists(p):
            return p
    none = os.path.join(ICONS, key + ".none")
    if os.path.exists(none):
        return ""
    os.makedirs(ICONS, exist_ok=True)
    try:
        if st.st_size > 512 * 1024 * 1024:
            raise ValueError("too big")
        with open(exe, "rb") as f:
            found = extract_icon(f.read())
    except (OSError, ValueError, struct.error, IndexError):
        found = None
    if not found:
        open(none, "w").close()
        return ""
    blob, ext = found
    p = os.path.join(ICONS, key + "." + ext)
    with open(p, "wb") as f:
        f.write(blob)
    return p


# ================================================================= runners

def _runner_from_dir(path, kind, label):
    for sub in ("bin", "files/bin", "dist/bin"):
        b = os.path.join(path, sub)
        wine = os.path.join(b, "wine")
        if not os.path.exists(wine):
            wine = os.path.join(b, "wine64")
        if os.path.exists(wine):
            return {"id": kind + ":" + os.path.basename(path), "label": label, "kind": kind,
                    "bin": b, "wine": wine, "wineserver": os.path.join(b, "wineserver")}
    return None


def _wineserver_near(bindir):
    for n in ("wineserver", "wineserver64"):
        p = os.path.join(bindir, n)
        if os.path.exists(p):
            return p
    return which("wineserver") or os.path.join(bindir, "wineserver")


def detect_runners():
    out = []
    # A 64-bit prefix wants the 64-bit loader where the distro ships two
    # (Debian's "wine" is a wrapper that picks the 32-bit one).
    wine = which("wine64") or (os.path.exists("/usr/lib/wine/wine64") and "/usr/lib/wine/wine64") or which("wine")
    if wine:
        b = os.path.dirname(wine)
        ver = ""
        try:
            ver = subprocess.run([wine, "--version"], capture_output=True, text=True, timeout=10).stdout.strip()
        except (OSError, subprocess.SubprocessError):
            pass
        out.append({"id": "system", "label": ver or "System Wine", "kind": "system", "bin": b,
                    "wine": wine, "wineserver": _wineserver_near(b),
                    "version": ver})
    if os.path.isdir(RUNNERS):
        for n in sorted(os.listdir(RUNNERS)):
            r = _runner_from_dir(os.path.join(RUNNERS, n), "custom", n)
            if r:
                out.append(r)
    steam_roots = [os.path.join(HOME, ".local/share/Steam"), os.path.join(HOME, ".steam/steam"),
                   os.path.join(HOME, ".var/app/com.valvesoftware.Steam/data/Steam")]
    seen = set()
    for root in steam_roots:
        for sub in ("compatibilitytools.d", "steamapps/common"):
            d = os.path.join(root, sub)
            if not os.path.isdir(d):
                continue
            for n in sorted(os.listdir(d)):
                if "proton" not in n.lower() or n in seen:
                    continue
                r = _runner_from_dir(os.path.join(d, n), "proton", n)
                if r:
                    seen.add(n)
                    out.append(r)
    return out


def find_runner(rid):
    runners = detect_runners()
    for r in runners:
        if r["id"] == rid:
            return r
    if runners:
        return runners[0]
    raise Fail("Wine is not installed", "pacman -S wine")


# ================================================================= cellars

def cellar_dir(cid):
    if not cid or "/" in cid or cid.startswith("."):
        raise Fail("No such cellar", str(cid))
    return os.path.join(CELLARS, cid)


def load_cellar(cid):
    d = cellar_dir(cid)
    cfg = read_json(os.path.join(d, "cellar.json"))
    if cfg is None:
        raise Fail("No such cellar", cid)
    cfg["id"] = cid
    cfg.setdefault("name", cid)
    cfg.setdefault("runner", "system")
    cfg.setdefault("programs", [])
    cfg.setdefault("env", {})
    cfg.setdefault("options", {})
    # "auto" was a short-lived virtual desktop size; it did not help the
    # clicks and showed FL Studio's empty window, so it means off now.
    if cfg["options"].get("virtualDesktop") == "auto":
        cfg["options"]["virtualDesktop"] = ""
    cfg["prefix"] = cfg.get("prefix") or os.path.join(d, "prefix")
    return cfg


def save_cellar(cfg):
    d = cellar_dir(cfg["id"])
    data = dict(cfg)
    if data.get("prefix") == os.path.join(d, "prefix"):
        data.pop("prefix")
    data.pop("id", None)
    write_json(os.path.join(d, "cellar.json"), data)


WEBVIEW2_ARGS = "--no-sandbox --disable-gpu"


def wine_env(cfg, runner=None, extra=None):
    runner = runner or find_runner(cfg.get("runner"))
    env = dict(os.environ)
    env["WINEPREFIX"] = cfg["prefix"]
    env["WINEARCH"] = "win64"
    env["WINE"] = runner["wine"]
    env["WINESERVER"] = runner["wineserver"]
    env["WINELOADER"] = runner["wine"]
    env["PATH"] = runner["bin"] + os.pathsep + env.get("PATH", "")
    opts = cfg.get("options", {})
    env["WINEDEBUG"] = DEBUG_LEVELS.get(opts.get("debug", "quiet"), "-all")
    overrides = ["winemenubuilder.exe=d"]
    # Off by default: without Gecko (Wine's browser engine) and Mono (.NET)
    # programs with an embedded page, such as FL Studio, stop at an error
    # and hang without a window.
    if opts.get("skipMonoGecko", False):
        overrides += ["mscoree=", "mshtml="]
    env["WINEDLLOVERRIDES"] = ";".join(overrides)
    if opts.get("esync"):
        env["WINEESYNC"] = "1"
    if opts.get("fsync"):
        env["WINEFSYNC"] = "1"
    if opts.get("dxvkHud"):
        env["DXVK_HUD"] = "fps,frametimes"
    # Edge WebView2 (FL Studio's FL Cloud and sound panels) stays an empty
    # white window under Wine with its sandbox and GPU drawing on.
    env.setdefault("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS", WEBVIEW2_ARGS)
    for k, v in (cfg.get("env") or {}).items():
        if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", k):
            env[k] = no_nul(str(v))
    for k, v in (extra or {}).items():
        if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", k):
            env[k] = no_nul(str(v))
    # Every Wine command of the cellar, so Wine's background processes,
    # whichever command starts them, see only the computer's own adapters.
    net = net_lib(cfg)
    if net:
        env["LD_PRELOAD"] = preload_join(net, env.get("LD_PRELOAD", ""))
    return clean_env(env)


def run_wine(cfg, args, timeout=600, env_extra=None, log=None, cwd=None):
    runner = find_runner(cfg.get("runner"))
    env = wine_env(cfg, runner, env_extra)
    try:
        p = subprocess.run(clean_cmd([runner["wine"]] + args), env=env, cwd=no_nul(cwd) or HOME, timeout=timeout,
                           stdout=log or subprocess.PIPE, stderr=subprocess.STDOUT if log else subprocess.PIPE,
                           stdin=subprocess.DEVNULL, text=True)
    except subprocess.TimeoutExpired:
        raise Fail("Wine took too long", " ".join(args[:2]))
    return p


def wineserver_wait(cfg, timeout=60):
    """Wait until the prefix's wineserver has written the registry and quit."""
    runner = find_runner(cfg.get("runner"))
    try:
        subprocess.run([runner["wineserver"], "-w"], env=wine_env(cfg, runner), timeout=timeout,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired):
        pass


def wineserver_kill(cfg):
    runner = find_runner(cfg.get("runner"))
    try:
        subprocess.run([runner["wineserver"], "-k"], env=wine_env(cfg, runner), timeout=30,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired):
        pass


def apply_reg(cfg, entries, wait=True):
    """Write values through Wine's regedit, then let wineserver save them."""
    text = build_reg(entries)
    fd, path = tempfile.mkstemp(suffix=".reg", prefix="sxm-cellar-")
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(b"\xff\xfe" + text.encode("utf-16-le"))
        p = run_wine(cfg, ["regedit", "/S", path], timeout=120)
        if p.returncode != 0:
            raise Fail("Wine's regedit failed", (p.stdout or "").strip()[-400:])
        if wait and not wine_processes(cfg, apps_only=True):
            wineserver_wait(cfg)
        # Still running: Wine has the values, its file gets them later.
        if wine_processes(cfg):
            record_pending(cfg, parse_reg_file(text))
    finally:
        try:
            os.unlink(path)
        except OSError:
            pass


TEMPLATES = {
    "music": {"label": "Music production", "winver": "win10", "audio": "pulse", "debug": "quiet",
              "fonts": True, "asio": True, "smoothing": True},
    "general": {"label": "General", "winver": "win10", "debug": "quiet", "fonts": False, "smoothing": True},
    "gaming": {"label": "Gaming", "winver": "win10", "debug": "quiet", "esync": True, "fsync": True,
               "components": ["dxvk", "vkd3d"]},
    "empty": {"label": "Empty", "winver": "win10", "debug": "quiet"},
}


def template_values(tpl, dpi=96):
    """Registry values a template sets after the prefix exists."""
    hkcu = "HKEY_CURRENT_USER"
    entries = [
        {"key": hkcu + "\\Software\\Wine\\DllOverrides", "values": [
            {"name": "winemenubuilder.exe", "type": "REG_SZ", "data": ""}]},
        {"key": hkcu + "\\Software\\Wine\\WineDbg", "values": [
            {"name": "ShowCrashDialog", "type": "REG_DWORD", "data": 0}]},
    ]
    desktop = []
    if tpl.get("smoothing"):
        desktop += [{"name": "FontSmoothing", "type": "REG_SZ", "data": "2"},
                    {"name": "FontSmoothingType", "type": "REG_DWORD", "data": 2},
                    {"name": "FontSmoothingGamma", "type": "REG_DWORD", "data": 1400},
                    {"name": "FontSmoothingOrientation", "type": "REG_DWORD", "data": 1}]
    if dpi and int(dpi) != 96:
        desktop.append({"name": "LogPixels", "type": "REG_DWORD", "data": int(dpi)})
    if desktop:
        entries.append({"key": hkcu + "\\Control Panel\\Desktop", "values": desktop})
    if tpl.get("audio"):
        entries.append({"key": hkcu + "\\Software\\Wine\\Drivers", "values": [
            {"name": "Audio", "type": "REG_SZ", "data": tpl["audio"]}]})
    return entries


def find_wineasio():
    for d in ("/usr/lib/wine/x86_64-windows", "/usr/lib64/wine/x86_64-windows", "/usr/lib/wine",
              "/usr/local/lib/wine/x86_64-windows", "/usr/lib/x86_64-linux-gnu/wine/x86_64-windows"):
        for n in ("wineasio64.dll", "wineasio.dll"):
            p = os.path.join(d, n)
            if os.path.exists(p):
                return p
    return ""


def cmd_create(a):
    name = (a.get("name") or "").strip()
    if not name:
        raise Fail("Give the cellar a name")
    tpl_id = a.get("template") or "general"
    tpl = TEMPLATES.get(tpl_id, TEMPLATES["general"])
    cid = slug(name)
    base = cid
    i = 2
    while os.path.exists(os.path.join(CELLARS, cid)):
        cid = "%s-%d" % (base, i)
        i += 1
    runner = find_runner(a.get("runner") or "system")
    cfg = {"id": cid, "name": name, "runner": runner["id"], "template": tpl_id,
           "created": int(time.time()), "programs": [], "env": {},
           "options": {"debug": tpl.get("debug", "quiet"), "esync": bool(tpl.get("esync")),
                       "fsync": bool(tpl.get("fsync")), "gamemode": False, "mangohud": False,
                       "virtualDesktop": ""}}
    d = cellar_dir(cid)
    os.makedirs(d)
    cfg["prefix"] = os.path.join(d, "prefix")
    save_cellar(cfg)
    try:
        step("Making the Windows folder", progress=0.1)
        p = run_wine(cfg, ["wineboot", "--init"], timeout=600)
        wineserver_wait(cfg, timeout=180)
        if not os.path.exists(os.path.join(cfg["prefix"], "system.reg")):
            raise Fail("Wine couldn't make the prefix", (p.stderr or p.stdout or "")[-400:])
        winver = a.get("winver") or tpl.get("winver", "win10")
        if winver in WINVERS and winver != "win10":
            step("Setting the Windows version", progress=0.4)
            run_wine(cfg, ["winecfg", "-v", winver], timeout=120)
        step("Setting up the registry", progress=0.55)
        apply_reg(cfg, template_values(tpl, a.get("dpi") or 96))
        notes = []
        if (a.get("asio", tpl.get("asio"))) and tpl.get("asio"):
            dll = find_wineasio()
            if dll:
                step("Registering WineASIO", progress=0.7)
                sysdir = os.path.join(cfg["prefix"], "drive_c", "windows", "system32")
                shutil.copy2(dll, os.path.join(sysdir, "wineasio64.dll" if "64" in os.path.basename(dll) else os.path.basename(dll)))
                run_wine(cfg, ["regsvr32", "/s", os.path.basename(dll)], timeout=120)
                notes.append("asio")
            else:
                notes.append("no-asio")
        comps = list(tpl.get("components", []))
        if a.get("fonts", tpl.get("fonts")) and tpl.get("fonts"):
            comps.insert(0, "corefonts")
        for verb in comps:
            if not which("winetricks"):
                notes.append("no-winetricks")
                break
            step("Installing %s" % verb, progress=0.8, verb=verb)
            ok = winetricks(cfg, verb)
            if not ok:
                notes.append("failed:" + verb)
        wineserver_wait(cfg)
    except BaseException:
        shutil.rmtree(d, ignore_errors=True)
        raise
    step("Ready", progress=1.0)
    return {"cellar": cid, "notes": notes}


def cellar_summary(cid, procs=None):
    cfg = load_cellar(cid)
    prefix = cfg["prefix"]
    procs = procs if procs is not None else scan_wine_procs()
    running = [p for p in procs if p["prefix"] == os.path.realpath(prefix)]
    return {"id": cid, "name": cfg["name"], "runner": cfg["runner"], "template": cfg.get("template", ""),
            "created": cfg.get("created", 0), "prefix": prefix, "exists": os.path.isdir(prefix),
            "running": any(not p["system"] for p in running), "server": bool(running),
            "programs": len([p for p in cfg["programs"] if p.get("pinned")]),
            "color": cfg.get("color", "")}


def cmd_list(a):
    out = []
    procs = scan_wine_procs()
    if os.path.isdir(CELLARS):
        for n in sorted(os.listdir(CELLARS)):
            if os.path.exists(os.path.join(CELLARS, n, "cellar.json")):
                try:
                    out.append(cellar_summary(n, procs))
                except Fail:
                    pass
    out.sort(key=lambda c: c["name"].lower())
    return {"cellars": out, "winetricks": bool(which("winetricks")), "wineasio": bool(find_wineasio()),
            "gamemode": bool(which("gamemoderun")), "mangohud": bool(which("mangohud")),
            "zstd": bool(which("zstd")), "root": ROOT}


def cmd_runners(a):
    return {"runners": [{k: r[k] for k in ("id", "label", "kind", "bin")} for r in detect_runners()]}


def cmd_size(a):
    cfg = load_cellar(a.get("cellar"))
    return {"bytes": dir_size(cfg["prefix"])}


def cmd_delete(a):
    cfg = load_cellar(a.get("cellar"))
    wineserver_kill(cfg)
    for p in cfg["programs"]:
        remove_desktop_entry(cfg["id"], p["id"])
    remove_url_handlers(cfg["id"])
    d = cellar_dir(cfg["id"])
    shutil.rmtree(d)
    return {"deleted": cfg["id"]}


def cmd_rename(a):
    cfg = load_cellar(a.get("cellar"))
    name = (a.get("name") or "").strip()
    if not name:
        raise Fail("Give the cellar a name")
    cfg["name"] = name
    save_cellar(cfg)
    for p in cfg["programs"]:
        if p.get("launcher"):
            write_desktop_entry(cfg, p)
    return {"cellar": cfg["id"]}


def cmd_clone(a):
    cfg = load_cellar(a.get("cellar"))
    name = (a.get("name") or "").strip() or cfg["name"] + " 2"
    cid = slug(name)
    base, i = cid, 2
    while os.path.exists(os.path.join(CELLARS, cid)):
        cid = "%s-%d" % (base, i)
        i += 1
    wineserver_wait(cfg, timeout=10)
    step("Copying the prefix", progress=0.2)
    dst = cellar_dir(cid)
    os.makedirs(dst)
    shutil.copytree(cfg["prefix"], os.path.join(dst, "prefix"), symlinks=True)
    new = dict(cfg)
    new.update({"id": cid, "name": name, "prefix": os.path.join(dst, "prefix"), "created": int(time.time())})
    new["programs"] = [dict(p, launcher=False) for p in cfg["programs"]]
    save_cellar(new)
    return {"cellar": cid}


def cmd_adopt(a):
    path = os.path.expanduser(a.get("path") or "")
    if not os.path.exists(os.path.join(path, "system.reg")):
        raise Fail("That folder is not a Wine prefix", path)
    name = (a.get("name") or os.path.basename(path.rstrip("/")) or "Imported").strip()
    cid = slug(name)
    base, i = cid, 2
    while os.path.exists(os.path.join(CELLARS, cid)):
        cid = "%s-%d" % (base, i)
        i += 1
    os.makedirs(cellar_dir(cid))
    cfg = {"id": cid, "name": name, "runner": "system", "template": "adopted", "created": int(time.time()),
           "programs": [], "env": {}, "options": {"debug": "quiet"}, "prefix": os.path.realpath(path)}
    save_cellar(cfg)
    return {"cellar": cid}


# ================================================================ programs

SKIP_EXE = re.compile(r"(^unins|uninstall|^setup|installer|updater|crashreport|helper|^vc_?redist|dxsetup|"
                      r"^wineboot|^winecfg|^iexplore|^wordpad|^notepad|^winhlp32|^regedit|^explorer)", re.I)


def _program_id(name, exe):
    return slug(name, "program")[:24] + "-" + short_hash((exe or name).lower())


def start_menu_dirs(prefix):
    out = []
    pd = resolve_ci(prefix, ["drive_c", "ProgramData", "Microsoft", "Windows", "Start Menu", "Programs"])
    if pd:
        out.append(pd)
    users = resolve_ci(prefix, ["drive_c", "users"])
    if users:
        for u in os.listdir(users):
            sm = resolve_ci(users, [u, "AppData", "Roaming", "Microsoft", "Windows", "Start Menu", "Programs"])
            if sm:
                out.append(sm)
    return out


def uninstall_entries(prefix):
    out = []
    for fname, base in (("system.reg", "Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall"),
                        ("system.reg", "Software\\Wow6432Node\\Microsoft\\Windows\\CurrentVersion\\Uninstall"),
                        ("user.reg", "Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall")):
        hive = load_hive(os.path.join(prefix, fname))
        for sub in hive.subkeys(base):
            path = base + "\\" + sub
            k = hive.get(path)
            vals = {n: v[2] for n, v in k[1].items()} if k else {}
            name = vals.get("displayname")
            if not name or vals.get("systemcomponent") == 1:
                continue
            root = "HKEY_LOCAL_MACHINE" if fname == "system.reg" else "HKEY_CURRENT_USER"
            out.append({"name": name, "publisher": vals.get("publisher", ""), "version": vals.get("displayversion", ""),
                        "location": vals.get("installlocation", ""), "icon": vals.get("displayicon", ""),
                        "uninstall": vals.get("uninstallstring", ""), "key": root + "\\" + path})
    return out


def scan_programs(cfg):
    prefix = cfg["prefix"]
    found = {}
    for d in start_menu_dirs(prefix):
        for dirpath, _dirs, files in os.walk(d):
            for f in files:
                if not f.lower().endswith(".lnk"):
                    continue
                try:
                    with open(os.path.join(dirpath, f), "rb") as fh:
                        lnk = parse_lnk(fh.read())
                except (OSError, ValueError, struct.error):
                    continue
                exe = to_unix(prefix, lnk["target"])
                if not exe or not exe.lower().endswith(".exe"):
                    continue
                name = f[:-4]
                if SKIP_EXE.search(os.path.basename(exe)) or re.search(r"uninstall|kaldır|readme|help|manual", name, re.I):
                    continue
                found.setdefault(os.path.realpath(exe).lower(), {
                    "name": name, "exe": exe, "args": lnk["args"], "source": "menu",
                    "folder": os.path.relpath(dirpath, d) if dirpath != d else ""})
    for u in uninstall_entries(prefix):
        icon_path = re.sub(r",\s*-?\d+$", "", u["icon"] or "").strip('"')
        exe = to_unix(prefix, icon_path) if icon_path.lower().endswith(".exe") else None
        loc = to_unix(prefix, u["location"]) if u["location"] else None
        match = None
        for key, prog in found.items():
            if (exe and key == os.path.realpath(exe).lower()) or (loc and key.startswith(os.path.realpath(loc).lower() + "/")):
                match = prog
                break
        if match:
            match.update({"publisher": u["publisher"], "version": u["version"], "uninstallKey": u["key"],
                          "uninstall": u["uninstall"]})
            if not exe:
                continue
        elif exe and not SKIP_EXE.search(os.path.basename(exe)):
            found.setdefault(os.path.realpath(exe).lower(), {
                "name": u["name"], "exe": exe, "args": "", "source": "installed", "folder": "",
                "publisher": u["publisher"], "version": u["version"], "uninstallKey": u["key"],
                "uninstall": u["uninstall"]})
    return list(found.values())


def merged_programs(cfg, scan=True):
    """Saved programs (pinned, renamed, hidden, added by hand) and found ones."""
    saved = {p["id"]: p for p in cfg["programs"]}
    by_exe = {os.path.realpath(p["exe"]).lower(): p for p in cfg["programs"] if p.get("exe")}
    out = []
    seen = set()
    for f in (scan_programs(cfg) if scan else []):
        key = os.path.realpath(f["exe"]).lower()
        s = by_exe.get(key)
        p = dict(f)
        p["id"] = s["id"] if s else _program_id(f["name"], f["exe"])
        if s:
            for k in ("name", "args", "env", "pinned", "hidden", "launcher", "added"):
                if k in s:
                    p[k] = s[k]
        seen.add(p["id"])
        out.append(p)
    for p in saved.values():
        if p["id"] not in seen and p.get("exe"):
            q = dict(p)
            q.setdefault("source", "manual")
            q["missing"] = not os.path.exists(p["exe"])
            out.append(q)
    for p in out:
        p.setdefault("args", "")
        p.setdefault("env", {})
        p["pinned"] = bool(p.get("pinned"))
        p["hidden"] = bool(p.get("hidden"))
        p["launcher"] = bool(p.get("launcher"))
        p["dir"] = os.path.dirname(p["exe"])
        p["winPath"] = to_win(cfg["prefix"], p["exe"])
        p["icon"] = icon_for(p["exe"])
    out.sort(key=lambda p: (not p["pinned"], p["hidden"], p["name"].lower()))
    return out


def find_program(cfg, pid):
    for p in merged_programs(cfg):
        if p["id"] == pid:
            return p
    raise Fail("No such program", pid)


def remember_program(cfg, prog, **changes):
    keep = ("id", "name", "exe", "args", "env", "pinned", "hidden", "launcher", "added")
    for s in cfg["programs"]:
        if s["id"] == prog["id"]:
            s.update(changes)
            break
    else:
        s = {k: prog[k] for k in keep if k in prog}
        s.update(changes)
        cfg["programs"].append(s)
    save_cellar(cfg)
    return s


def cmd_programs(a):
    cfg = load_cellar(a.get("cellar"))
    return {"programs": merged_programs(cfg)}


def cmd_add_program(a):
    cfg = load_cellar(a.get("cellar"))
    path = os.path.expanduser(a.get("path") or "")
    if not os.path.isfile(path):
        raise Fail("That file doesn't exist", path)
    name = a.get("name") or os.path.splitext(os.path.basename(path))[0]
    prog = {"id": _program_id(name, path), "name": name, "exe": path, "args": "", "env": {},
            "pinned": True, "added": True}
    remember_program(cfg, prog, pinned=True)
    return {"program": prog["id"]}


def cmd_set_program(a):
    cfg = load_cellar(a.get("cellar"))
    prog = find_program(cfg, a.get("program"))
    changes = {}
    for k in ("name", "args", "pinned", "hidden"):
        if k in a:
            changes[k] = a[k]
    if "env" in a and isinstance(a["env"], dict):
        changes["env"] = {k: str(v) for k, v in a["env"].items() if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", k)}
    if a.get("forget"):
        cfg["programs"] = [p for p in cfg["programs"] if p["id"] != prog["id"]]
        save_cellar(cfg)
        remove_desktop_entry(cfg["id"], prog["id"])
        return {"program": prog["id"]}
    s = remember_program(cfg, prog, **changes)
    if s.get("launcher"):
        write_desktop_entry(cfg, dict(prog, **s))
    return {"program": prog["id"]}


def desktop_path(cid, pid):
    return os.path.join(APPS, "sxm-cellar-%s-%s.desktop" % (cid, pid))


def self_command():
    linked = which("sxm-cellar")
    return [linked] if linked else ["python3", os.path.abspath(__file__)]


def _desktop_quote(s):
    if re.match(r"^[A-Za-z0-9_./:+=,-]+$", s):
        return s
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("`", "\\`").replace("$", "\\$") + '"'


def write_desktop_entry(cfg, prog):
    os.makedirs(APPS, exist_ok=True)
    cmd = " ".join(_desktop_quote(x) for x in self_command() + ["run", cfg["id"], prog["id"]])
    icon = prog.get("icon") or icon_for(prog.get("exe", "")) or "wine"
    lines = ["[Desktop Entry]", "Type=Application", "Name=" + prog["name"].replace("\n", " "),
             "Comment=SxMcellar · " + cfg["name"].replace("\n", " "), "Exec=" + cmd.replace("%", "%%"),
             "Icon=" + icon, "Categories=Wine;", "StartupWMClass=" + os.path.basename(prog["exe"]).lower(),
             "X-SxMcellar=%s/%s" % (cfg["id"], prog["id"]), ""]
    with open(desktop_path(cfg["id"], prog["id"]), "w", encoding="utf-8") as f:
        f.write("\n".join(lines))


def remove_desktop_entry(cid, pid):
    try:
        os.unlink(desktop_path(cid, pid))
    except OSError:
        pass


def cmd_launcher(a):
    cfg = load_cellar(a.get("cellar"))
    prog = find_program(cfg, a.get("program"))
    on = bool(a.get("on", True))
    remember_program(cfg, prog, launcher=on)
    if on:
        write_desktop_entry(cfg, prog)
    else:
        remove_desktop_entry(cfg["id"], prog["id"])
    return {"program": prog["id"], "launcher": on, "path": desktop_path(cfg["id"], prog["id"])}


# ============================================================== processes

SYSTEM_EXE = {"wineserver", "services.exe", "winedevice.exe", "plugplay.exe", "explorer.exe", "rpcss.exe",
              "svchost.exe", "conhost.exe", "start.exe", "tabtip.exe", "rundll32.exe", "wineboot.exe",
              "winemenubuilder.exe", "mscorsvw.exe", "wine-preloader", "wine64-preloader"}
# Windows services and updaters that programs leave behind. They are not
# "running" programs, and as they never quit, they kept winetricks (which
# waits for every Wine process) waiting forever: stopped before an install.
BACKGROUND_EXE = {"lsass.exe", "microsoftedgeupdate.exe", "microsoftedgeupdatebroker.exe",
                  "microsoftedgeupdatecore.exe", "microsoftedgeupdatecomregistershell64.exe",
                  "msedgewebview2.exe", "crashpad_handler.exe", "ngen.exe", "ngentask.exe", "winedbg.exe"}


def scan_wine_procs(proc="/proc"):
    """Every Wine process of this user: pid, prefix, exe name, system flag."""
    out = []
    uid = os.getuid()
    try:
        pids = [d for d in os.listdir(proc) if d.isdigit()]
    except OSError:
        return out
    for pid in pids:
        base = os.path.join(proc, pid)
        try:
            if os.stat(base).st_uid != uid:
                continue
            with open(os.path.join(base, "environ"), "rb") as f:
                env = f.read()
            if b"WINEPREFIX=" not in env:
                continue
            with open(os.path.join(base, "cmdline"), "rb") as f:
                cmd = f.read().split(b"\0")
        except OSError:
            continue
        prefix = ""
        for item in env.split(b"\0"):
            if item.startswith(b"WINEPREFIX="):
                prefix = os.path.realpath(item[11:].decode("utf-8", "replace"))
        args = [c.decode("utf-8", "replace") for c in cmd if c]
        if not args:
            continue
        first = args[0].replace("\\", "/")
        name = os.path.basename(first)
        if name in ("wine", "wine64", "wine-preloader", "wine64-preloader") and len(args) > 1:
            name = os.path.basename(args[1].replace("\\", "/"))
        if not (name.lower().endswith(".exe") or name == "wineserver"):
            continue
        out.append({"pid": int(pid), "prefix": prefix, "name": name, "cmd": " ".join(args)[:300],
                    "system": name.lower() in SYSTEM_EXE or name.lower() in BACKGROUND_EXE,
                    "background": name.lower() in BACKGROUND_EXE})
    return out


def mark_windows(procs, window_pids):
    """window: True/False by the compositor's window list, None when unknown.
    window_pids holds pids and "class:<name>" for each window's class: a
    Wine window may report another pid (XWayland), but its class is the
    program's file name."""
    out = []
    for p in procs:
        q = dict(p)
        q["window"] = None if window_pids is None else (
            p["pid"] in window_pids or "class:" + p["name"].lower() in window_pids)
        out.append(q)
    return out


def window_pids():
    """Pids and classes of the windows on Hyprland; None without hyprctl."""
    if not which("hyprctl"):
        return None
    try:
        r = subprocess.run(["hyprctl", "-j", "clients"], capture_output=True, text=True, timeout=5)
        out = set()
        for c in json.loads(r.stdout or "[]"):
            if isinstance(c, dict):
                out.add(c.get("pid"))
                for k in ("class", "initialClass"):
                    if c.get(k):
                        out.add("class:" + str(c[k]).lower())
        return out
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return None


def shown_file(cfg):
    return os.path.join(CACHE_DIR, "shown", cfg["id"] + ".json")


def proc_start(pid, proc="/proc"):
    """When the process started, in clock ticks since boot; -1 if gone."""
    try:
        with open(os.path.join(proc, str(pid), "stat")) as f:
            return int(f.read().rsplit(")", 1)[1].split()[19])
    except (OSError, ValueError, IndexError):
        return -1


def mark_shown(cfg, pids):
    """Remember the runs that showed a window: one without a window now is
    closing, not stuck (FL Studio writes its settings and its unlock on the
    way out, and takes a while)."""
    path = shown_file(cfg)
    have = read_json(path, {}) or {}
    now = {str(pid): proc_start(pid) for pid in pids}
    now = {k: v for k, v in now.items() if v >= 0}
    if all(have.get(k) == v for k, v in now.items()):
        return False
    alive = {k: v for k, v in have.items() if proc_start(k) == v}
    alive.update(now)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    write_json(path, alive)
    return True


def was_shown(cfg, pid):
    start = (read_json(shown_file(cfg), {}) or {}).get(str(pid))
    return start is not None and start == proc_start(pid)


def stop_stuck(cfg, exe, min_age=20, closing_wait=60, sleep=time.sleep):
    """Stop an earlier run of exe that has been going without a window: a
    program that allows one copy only hands the new start to it, so
    nothing would open. A run that had a window and lost it is closing:
    it gets time to save first, as stopping it then loses what it was
    writing (FL Studio's settings, folders and unlock). Returns the pids
    it stopped and those it waited for."""
    owners = window_pids()
    if owners is None or not exe:
        return [], []
    stuck, closing = [], []
    for p in mark_windows(wine_processes(cfg, apps_only=True), owners):
        if p["name"].lower() == exe.lower() and p["window"] is False:
            if was_shown(cfg, p["pid"]):
                closing.append(p["pid"])
            elif proc_age(p["pid"]) >= min_age:
                stuck.append(p["pid"])
    if closing:
        step("Waiting for the program to finish closing", progress=0.1)
        for _ in range(int(closing_wait * 2)):
            if not any(os.path.exists("/proc/%d" % pid) for pid in closing):
                break
            sleep(0.5)
        # Still there after a minute: it hangs on the way out.
        stuck += [pid for pid in closing if os.path.exists("/proc/%d" % pid)]
    stopped = []
    for pid in stuck:
        try:
            os.kill(pid, signal.SIGTERM)
            stopped.append(pid)
        except OSError:
            pass
    for _ in range(25):
        if not any(os.path.exists("/proc/%d" % pid) for pid in stopped):
            break
        sleep(0.2)
    for pid in stopped:
        try:
            os.kill(pid, signal.SIGKILL)
        except OSError:
            pass
    return stopped, [pid for pid in closing if pid not in stopped]


def proc_age(pid, proc="/proc"):
    """Seconds since the process started, or -1."""
    try:
        with open(os.path.join(proc, str(pid), "stat")) as f:
            fields = f.read().rsplit(")", 1)[1].split()
        with open(os.path.join(proc, "uptime")) as f:
            up = float(f.read().split()[0])
        return max(0, int(up - int(fields[19]) / os.sysconf("SC_CLK_TCK")))
    except (OSError, ValueError, IndexError):
        return -1


def wine_processes(cfg, apps_only=False):
    real = os.path.realpath(cfg["prefix"])
    return [p for p in scan_wine_procs() if p["prefix"] == real and not (apps_only and p["system"])]


def cmd_ps(a):
    cfg = load_cellar(a.get("cellar"))
    procs = mark_windows(wine_processes(cfg), window_pids())
    for p in procs:
        p["age"] = proc_age(p["pid"])
    return {"processes": procs}


def cmd_kill(a):
    cfg = load_cellar(a.get("cellar"))
    pid = a.get("pid")
    if pid:
        mine = {p["pid"] for p in wine_processes(cfg)}
        if int(pid) not in mine:
            raise Fail("That program isn't running in this cellar")
        os.kill(int(pid), signal.SIGTERM)
        return {"killed": int(pid)}
    wineserver_kill(cfg)
    return {"killed": "all"}


# ==================================================================== run

def launch(cfg, argv, cwd, label, env_extra=None, wrap=True, shown=None):
    """Start a Wine command in the background, output in a log file."""
    runner = find_runner(cfg.get("runner"))
    env = wine_env(cfg, runner, env_extra)
    opts = cfg.get("options", {})
    cmd = [runner["wine"]] + argv
    if wrap and not opts.get("keepShapes"):
        shim = noshape_lib(cfg)
        if shim:
            env["LD_PRELOAD"] = preload_join(shim, env.get("LD_PRELOAD", ""))
    vd = opts.get("virtualDesktop") or ""
    if vd and re.match(r"^\d{3,5}x\d{3,5}$", vd) and wrap:
        cmd = [runner["wine"], "explorer", "/desktop=sxmcellar-%s,%s" % (cfg["id"], vd)] + argv
    if wrap and opts.get("mangohud") and which("mangohud"):
        cmd = ["mangohud"] + cmd
    if wrap and opts.get("gamemode") and which("gamemoderun"):
        cmd = ["gamemoderun"] + cmd
    os.makedirs(LOGS, exist_ok=True)
    log_path = log_path_for(cfg, label)
    log = open(log_path, "w", encoding="utf-8")
    head = cmd if shown is None else cmd[:len(cmd) - len(argv)] + list(shown)
    log.write("# %s\n# %s\n# WINEPREFIX=%s WINEDEBUG=%s\n\n" % (time.strftime("%Y-%m-%d %H:%M:%S"),
              " ".join(head), cfg["prefix"], env.get("WINEDEBUG", "")))
    log.flush()
    cmd = clean_cmd(cmd)
    cwd = no_nul(cwd)
    p = subprocess.Popen(cmd, env=env, cwd=cwd if cwd and os.path.isdir(cwd) else HOME, stdout=log,
                         stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, start_new_session=True)
    log.close()
    cfg["lastRun"] = int(time.time())
    save_cellar(cfg)
    return p, log_path


def target_argv(cfg, target, args=""):
    """A program id or a file -> (argv for wine, working dir, label)."""
    path = os.path.expanduser(target or "")
    extra = split_args(args)
    if path and os.path.isfile(path):
        low = path.lower()
        if low.endswith(".msi"):
            return ["msiexec", "/i", path] + extra, os.path.dirname(path), os.path.basename(path)
        if low.endswith((".bat", ".cmd")):
            return ["cmd", "/c", path] + extra, os.path.dirname(path), os.path.basename(path)
        if low.endswith(".lnk"):
            return ["start", "/unix", path] + extra, os.path.dirname(path), os.path.basename(path)
        if low.endswith(".reg"):
            raise Fail("Import .reg files from the Registry page")
        return [path] + extra, os.path.dirname(path), os.path.basename(path)
    prog = find_program(cfg, target)
    exe = no_nul(prog["exe"])
    if not os.path.isfile(exe):
        raise Fail("The program's file is gone", exe)
    return [exe] + split_args(no_nul(prog.get("args", ""))) + extra, os.path.dirname(exe), no_nul(prog["name"])


def split_args(text):
    if isinstance(text, list):
        return [str(x) for x in text]
    import shlex
    try:
        return shlex.split(text or "")
    except ValueError:
        raise Fail("The arguments have an unclosed quote")


def missing_runtime(prefix):
    """Which of Gecko and Mono a prefix lacks."""
    win = os.path.join(prefix, "drive_c", "windows")
    out = []
    if not any(os.path.isdir(os.path.join(win, d, "gecko")) for d in ("system32", "syswow64")):
        out.append("gecko")
    if not os.path.isdir(os.path.join(win, "mono")):
        out.append("mono")
    return out


def ensure_runtime(cfg):
    """Cellars made before Gecko and Mono were on: put them in once (wineboot -u
    installs them from the wine-gecko / wine-mono packages, or offers to
    download them). Returns what was missing, or []."""
    if cfg.get("options", {}).get("skipMonoGecko", False):
        return []
    missing = missing_runtime(cfg["prefix"])
    tried = cfg.get("runtimeTried") or ""
    if not missing or tried == cfg.get("runner", ""):
        return []
    step("Installing Wine's browser engine and .NET (once)", progress=0.3)
    run_wine(cfg, ["wineboot", "-u"], timeout=900)
    wineserver_wait(cfg, timeout=180)
    cfg = load_cellar(cfg["id"])
    cfg["runtimeTried"] = cfg.get("runner", "")
    save_cellar(cfg)
    return missing


HINTS = (
    ("gecko", re.compile(r"Gecko|mshtml|embedded (browser|web)", re.I)),
    ("mono", re.compile(r"Wine Mono|mscoree|\.NET Framework", re.I)),
    ("crash", re.compile(r"Unhandled (page fault|exception)|wine: Call from .* to unimplemented", re.I)),
)


def log_hint(text):
    """What a program's log points at: gecko, mono, crash or ""."""
    for name, rx in HINTS:
        if rx.search(text or ""):
            return name
    return ""


def log_path_for(cfg, label):
    return os.path.join(LOGS, "%s-%s.log" % (cfg["id"], slug(label, "run")))


def newest_log_for_exe(cfg, exe):
    """The latest of this cellar's logs whose command ran `exe`."""
    best, when = "", -1
    try:
        names = os.listdir(LOGS)
    except OSError:
        return ""
    for n in names:
        if not (n.startswith(cfg["id"] + "-") and n.endswith(".log")):
            continue
        p = os.path.join(LOGS, n)
        try:
            with open(p, encoding="utf-8", errors="replace") as f:
                head = f.read(4096).split("\n")[1]
            m = os.path.getmtime(p)
        except (OSError, IndexError):
            continue
        if exe and exe.lower() in head.lower().replace("\\", "/") and m > when:
            best, when = p, m
    return best


def cmd_log(a):
    cfg = load_cellar(a.get("cellar"))
    path = log_path_for(cfg, a.get("label") or "")
    if not os.path.isfile(path):
        path = newest_log_for_exe(cfg, a.get("exe") or a.get("label") or "")
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            text = f.read()
    except OSError:
        raise Fail("No log for that program yet")
    text = text[-12000:]
    return {"path": path, "text": text, "hint": log_hint(text)}


def cmd_run(a):
    cfg = load_cellar(a.get("cellar"))
    target = a.get("target") or a.get("program") or ""
    argv, cwd, label = target_argv(cfg, target, a.get("args", ""))
    env_extra = {}
    if not os.path.isfile(os.path.expanduser(target)):
        env_extra = find_program(cfg, target).get("env", {})
    exe = os.path.basename(argv[0].replace("\\", "/")) if argv else ""
    stopped, waited = stop_stuck(cfg, exe)
    restarted = bool(stopped)
    stable_serial(cfg)
    if prefix_lacks_shim(cfg, net_lib(cfg)) and not [
            p for p in wine_processes(cfg, apps_only=True) if p["name"].lower() not in BACKGROUND_APPS]:
        # Started before the adapter shim: start Wine's background anew
        # (no program is open, only Wine's and Edge's own helpers).
        wineserver_kill(cfg)
        wineserver_wait(cfg, timeout=20)
    prepared = ensure_runtime(cfg)
    if prepared:
        cfg = load_cellar(cfg["id"])
    webview2_compat(cfg)
    x11_compat(cfg)
    midi_compat(cfg)
    sync_url_handlers(cfg)
    if is_fl(exe):
        try:
            license_log(cfg, "açılış")
        except Exception:  # noqa: BLE001 - a note for the report must not stop the start
            pass
    p, log = launch(cfg, argv, cwd, label, env_extra)
    watch_blank(cfg, exe)
    return {"pid": p.pid, "log": log, "label": label, "exe": exe, "prepared": prepared, "restarted": restarted,
            "waited": bool(waited)}



NOSHAPE_SRC = os.path.join(os.path.dirname(os.path.realpath(__file__)), "cellar", "noshape.c")


def build_shim(name, src):
    """scripts/cellar/<name>.c built once with the system C compiler into
    the cache, rebuilt when the source is newer. None without a compiler
    or the source."""
    try:
        stamp = os.stat(src).st_mtime_ns
    except OSError:
        return None
    out = os.path.join(CACHE_DIR, name + ".so")
    try:
        if os.stat(out).st_mtime_ns >= stamp:
            return out
    except OSError:
        pass
    cc = which("cc") or which("gcc") or which("clang")
    if not cc:
        return None
    os.makedirs(CACHE_DIR, exist_ok=True)
    tmp = out + ".%d" % os.getpid()
    try:
        r = subprocess.run([cc, "-shared", "-fPIC", "-O2", "-o", tmp, src, "-ldl", "-lpthread"],
                           capture_output=True, text=True, timeout=60)
        if r.returncode != 0 or not os.path.isfile(tmp):
            return None
        os.replace(tmp, out)
    except (OSError, subprocess.TimeoutExpired):
        return None
    finally:
        try:
            os.unlink(tmp)
        except OSError:
            pass
    return out


def noshape_lib(cfg, src=None):
    """The shim that keeps Wine's see-through windows from getting black
    boxes on XWayland (scripts/cellar/noshape.c). None with Wine's Wayland
    driver, or without a compiler or the source."""
    try:
        user = load_hive(os.path.join(cfg["prefix"], "user.reg"))
        if str(user.value("Software\\Wine\\Drivers", "Graphics") or "").lower().startswith("wayland"):
            return None
    except OSError:
        return None
    return build_shim("noshape", src or NOSHAPE_SRC)


NETSHIM_SRC = os.path.join(os.path.dirname(os.path.realpath(__file__)), "cellar", "netshim.c")
# Interfaces that Docker, virtual machines and VPNs add and remove; the C
# shim leaves the same ones out of what Wine sees.
VIRTUAL_IFACES = ("veth", "docker", "br-", "virbr", "vnet", "tun", "tap", "wg", "tailscale", "zt", "lxc", "lxd",
                  "podman", "cni", "flannel", "cali", "vboxnet", "vmnet", "ifb", "dummy", "kube", "nordlynx",
                  "proton", "ppp", "vxlan", "genev", "sit", "gre", "ip6tnl", "erspan")


def net_lib(cfg, src=None):
    """The shim that shows Wine only the computer's own network adapters
    (scripts/cellar/netshim.c), so a program that ties its unlock to the
    machine sees the same machine at every start. Off with keepAdapters."""
    if (cfg.get("options") or {}).get("keepAdapters"):
        return None
    return build_shim("netshim", src or NETSHIM_SRC)


def wine_adapters(net="/sys/class/net"):
    """The interfaces the shim lets Wine see."""
    try:
        return [n for n in sorted(os.listdir(net)) if not n.startswith(VIRTUAL_IFACES)]
    except OSError:
        return []


def preload_join(*parts):
    seen, out = set(), []
    for part in parts:
        for lib in (part or "").split():
            if lib not in seen:
                seen.add(lib)
                out.append(lib)
    return " ".join(out)


# Helpers that keep a prefix up with no program of the user's open.
BACKGROUND_APPS = {"microsoftedgeupdate.exe", "explorer.exe", "conhost.exe", "start.exe", "winemenubuilder.exe",
                   "rundll32.exe", "msedgewebview2.exe"}


def prefix_lacks_shim(cfg, shim, proc="/proc"):
    """Wine's background processes (where Windows programs get their list
    of network adapters) started before the shim was there."""
    if not shim:
        return False
    for p in wine_processes(cfg):
        if p["name"].lower() not in ("winedevice.exe", "services.exe"):
            continue
        try:
            with open(os.path.join(proc, str(p["pid"]), "environ"), "rb") as f:
                env = f.read().split(b"\0")
        except OSError:
            continue
        pre = [e[len(b"LD_PRELOAD="):].decode("utf-8", "replace") for e in env if e.startswith(b"LD_PRELOAD=")]
        if not pre or shim not in pre[0].split():
            return True
    return False


def stable_serial(cfg):
    """Give drive C: a serial number of its own (Wine reads it from
    drive_c/.windows-serial), the same at every start: one more thing a
    program's unlock may be tied to."""
    path = os.path.join(cfg["prefix"], "drive_c", ".windows-serial")
    if os.path.exists(path) or not os.path.isdir(os.path.dirname(path)):
        return False
    serial = int(hashlib.sha256(("%s:%s" % (cfg["id"], cfg.get("created", ""))).encode()).hexdigest()[:8], 16)
    try:
        with open(path, "w") as f:
            f.write("%X\n" % (serial or 1))
    except OSError:
        return False
    return True


# PipeWire's own ALSA sequencer ports. FL Studio turns them on as MIDI
# inputs, can't open them, and says "the driver was not enabled" at start.
PIPEWIRE_MIDI = ("PipeWire-System - input", "PipeWire-RT-Event - input")


def midi_compat(cfg):
    """Turn PipeWire's ports off in each FL Studio's MIDI input list, before
    FL Studio starts (it writes its own list when it quits). Real MIDI
    devices are left as they are. Returns the ports turned off."""
    names = {p["name"].lower() for p in wine_processes(cfg, apps_only=True)}
    if names & {"fl.exe", "fl64.exe"}:
        return []
    user = load_hive(os.path.join(cfg["prefix"], "user.reg"))
    versions = [v for v in user.subkeys("Software\\Image-Line") if re.match(r"^FL Studio\b", v, re.I)]
    entries, off = [], []
    for v in versions:
        base = "Software\\Image-Line\\%s\\Devices\\MIDI input" % v
        ports = {n.lower(): n for n in PIPEWIRE_MIDI}
        for n in user.subkeys(base):
            if n.lower().startswith("pipewire-"):
                ports[n.lower()] = n
        for n in sorted(ports.values()):
            k = user.get(base + "\\" + n)
            old = k[1].get("enabled") if k else None
            if old is not None and str(old[2]).strip() in ("0", ""):
                continue
            vtype = TYPE_NAMES.get(old[1], "REG_SZ") if old else "REG_SZ"
            entries.append({"key": "HKEY_CURRENT_USER\\" + base + "\\" + n,
                            "values": [{"name": old[0] if old else "Enabled", "type": vtype,
                                        "data": 0 if vtype == "REG_DWORD" else "0"}]})
            off.append("%s: %s" % (v, n))
    if not entries:
        return []
    try:
        apply_reg(cfg, entries)
    except Fail:
        return []
    return off


def x11_compat(cfg):
    """On Hyprland, Wine draws its windows' title bars and borders itself
    (winecfg: let the window manager decorate windows, off). Hyprland draws
    none, and with Wine waiting for a frame from it, Windows programs put
    their contents a title bar's height off: clicks landed a row away.
    Set once, when the cellar has no choice of its own."""
    if not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        return False
    user = load_hive(os.path.join(cfg["prefix"], "user.reg"))
    if user.value("Software\\Wine\\X11 Driver", "Decorated") is not None:
        return False
    try:
        apply_reg(cfg, [{"key": "HKEY_CURRENT_USER\\Software\\Wine\\X11 Driver",
                         "values": [{"name": "Decorated", "type": "REG_SZ", "data": "N"}]}])
    except Fail:
        return False
    return True


def webview2_compat(cfg):
    """Edge WebView2 (FL Studio's FL Cloud and news panels) draws only an
    empty white window under Wine unless it is told it runs on Windows 7.
    Set once, for msedgewebview2.exe only, when WebView2 is installed."""
    drive = os.path.join(cfg["prefix"], "drive_c")
    if not any(os.path.isdir(os.path.join(drive, pf, "Microsoft", "EdgeWebView"))
               for pf in ("Program Files (x86)", "Program Files")):
        return False
    user = load_hive(os.path.join(cfg["prefix"], "user.reg"))
    if user.value("Software\\Wine\\AppDefaults\\msedgewebview2.exe", "Version"):
        return False
    try:
        apply_reg(cfg, [{"key": "HKEY_CURRENT_USER\\Software\\Wine\\AppDefaults\\msedgewebview2.exe",
                         "values": [{"name": "Version", "type": "REG_SZ", "data": "win7"}]}])
    except Fail:
        return False
    return True


# ============================================================== links back

# Schemes Wine and Windows handle themselves, or that a Linux browser must
# keep: never handed to a cellar.
OWN_SCHEMES = {"http", "https", "ftp", "ftps", "file", "mailto", "news", "nntp", "snews", "telnet",
               "rlogin", "tn3270", "gopher", "ldap", "res", "about", "javascript", "data", "shell",
               "search", "search-ms", "callto", "tel", "sms", "steam", "irc", "ircs", "xmpp", "magnet"}
SCHEME_RE = re.compile(r"^[a-z][a-z0-9+.-]{1,40}$")


SECRET_KEY = r"[\w.-]*(?:token|secret|passw(?:or)?d|auth\w*|session\w*|ticket|cookie|bearer|signature|nonce|jwt|credential\w*|assertion|code|key)"


def hide_secrets(text, schemes=()):
    """Sign-in links and their tokens out of a log or a report: a link of a
    program's own scheme keeps only its scheme (FL Studio's sign-in comes
    back as flstudio:...token=...), web links lose their query, and any
    token=, code=, key= ... value is hidden."""
    s = str(text)
    names = {x.lower() for x in schemes if SCHEME_RE.match(str(x).lower())} | {"flstudio"}
    for sc in sorted(names):
        s = re.sub(r"(?i)(?<![\w+.-])(" + re.escape(sc) + r"):(?!<gizli>)[^\s\"'<>]+", r"\1:<gizli>", s)
    s = re.sub(r"(?i)\b(https?://[^\s?#\"'<>]+)[?#][^\s\"'<>]*", r"\1?<gizli>", s)
    s = re.sub(r"(?i)(\"" + SECRET_KEY + r"\"\s*:\s*)\"[^\"]*\"", r'\1"<gizli>"', s)
    # Not NAME=value environment lines (XDG_SESSION_TYPE=...).
    s = re.sub(r"(?i)(?<![\w.-])(?!(?-i:[A-Z0-9_]+)=)(" + SECRET_KEY + r")=(?!<gizli>)[^\s&;,\"'<>]+", r"\1=<gizli>", s)
    s = re.sub(r"\beyJ[\w-]{8,}\.[\w-]{8,}\.[\w-]*", "<gizli>", s)
    return s


def scrub_url_logs(cfg):
    """Rewrite this cellar's link logs (wine start <link>) with the link's
    token hidden; older ones carry it."""
    prefix = "%s-url-" % cfg.get("id", "")
    try:
        names = [n for n in os.listdir(LOGS) if n.startswith(prefix) and n.endswith(".log")]
    except OSError:
        return
    try:
        schemes = list(url_protocols(cfg))
    except OSError:
        schemes = []
    for n in names:
        path = os.path.join(LOGS, n)
        try:
            with open(path, encoding="utf-8", errors="replace") as f:
                text = f.read()
            clean = hide_secrets(text, schemes + [n[len(prefix):-4]])
            if clean != text:
                with open(path, "w", encoding="utf-8") as f:
                    f.write(clean)
        except OSError:
            pass


def url_protocols(cfg):
    """Link schemes the cellar's programs registered as Windows does it: a
    class key with a "URL Protocol" value and an open command. A program
    that signs in through the browser is sent back with such a link
    (FL Studio's "Sign in and unlock"), and a Linux browser can't open it
    unless the link is handed to the cellar."""
    found = {}
    for hive_name in ("system.reg", "user.reg"):
        h = load_hive(os.path.join(cfg["prefix"], hive_name))
        for name in h.subkeys("Software\\Classes"):
            scheme = name.lower()
            if not SCHEME_RE.match(scheme) or scheme in OWN_SCHEMES or scheme.startswith(("ms-", "microsoft")):
                continue
            base = "Software\\Classes\\" + name
            if h.value(base, "URL Protocol") is None:
                continue
            command = h.value(base + "\\shell\\open\\command", "") or ""
            if not isinstance(command, str) or not command.strip():
                continue
            low = command.lower()
            if "winebrowser" in low or "iexplore" in low or "msedge" in low:
                continue
            found[scheme] = command
    return found


def url_dde(cfg, scheme):
    """Whether the scheme's open command talks to the running program over
    DDE (shell\\open\\ddeexec) instead of starting it with the link."""
    for hive_name in ("user.reg", "system.reg"):
        h = load_hive(os.path.join(cfg["prefix"], hive_name))
        for name in h.subkeys("Software\\Classes"):
            if name.lower() == scheme and h.get("Software\\Classes\\%s\\shell\\open\\ddeexec" % name):
                return True
    return False


def url_handler_path(cid, scheme):
    return os.path.join(APPS, "sxm-cellar-%s-url-%s.desktop" % (cid, scheme))


def sync_url_handlers(cfg):
    """One hidden launcher entry per scheme, so the browser hands those links
    to this cellar; entries of schemes the cellar no longer has go. Returns
    the schemes handled."""
    if (cfg.get("options") or {}).get("noUrlHandlers"):
        schemes = {}
    else:
        try:
            schemes = url_protocols(cfg)
        except OSError:
            return []
    changed = []
    os.makedirs(APPS, exist_ok=True)
    for scheme in sorted(schemes):
        cmd = " ".join(_desktop_quote(x) for x in self_command() + ["open-url", cfg["id"]])
        text = "\n".join(["[Desktop Entry]", "Type=Application",
                          "Name=SxMcellar · %s (%s)" % (cfg["name"].replace("\n", " "), scheme),
                          "Exec=" + cmd.replace("%", "%%") + " %u", "Icon=wine", "NoDisplay=true",
                          "MimeType=x-scheme-handler/%s;" % scheme,
                          "X-SxMcellar=%s/url" % cfg["id"], ""])
        path = url_handler_path(cfg["id"], scheme)
        try:
            with open(path, encoding="utf-8") as f:
                if f.read() == text:
                    continue
        except OSError:
            pass
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        changed.append(scheme)
    prefix = "sxm-cellar-%s-url-" % cfg["id"]
    try:
        names = os.listdir(APPS)
    except OSError:
        names = []
    removed = False
    for n in names:
        if n.startswith(prefix) and n.endswith(".desktop") and n[len(prefix):-8] not in schemes:
            try:
                os.unlink(os.path.join(APPS, n))
                removed = True
            except OSError:
                pass
    if changed or removed:
        if which("update-desktop-database"):
            _out(["update-desktop-database", APPS], timeout=20)
        for scheme in changed:
            # Only where no program has the scheme yet: a choice of theirs stays.
            if which("xdg-mime") and not _out(["xdg-mime", "query", "default", "x-scheme-handler/" + scheme]).strip():
                _out(["xdg-mime", "default", os.path.basename(url_handler_path(cfg["id"], scheme)),
                      "x-scheme-handler/" + scheme], timeout=20)
    return sorted(schemes)


def remove_url_handlers(cid):
    prefix = "sxm-cellar-%s-url-" % cid
    try:
        names = os.listdir(APPS)
    except OSError:
        return
    for n in names:
        if n.startswith(prefix) and n.endswith(".desktop"):
            try:
                os.unlink(os.path.join(APPS, n))
            except OSError:
                pass


def cmd_open_url(a):
    """A link the browser handed over: to the program that registered it."""
    cfg = load_cellar(a.get("cellar"))
    url = no_nul(str(a.get("url") or "")).strip()
    scheme = url.split(":", 1)[0].lower() if ":" in url else ""
    if len(url) > 8192 or any(c in url for c in "\r\n\t") or not SCHEME_RE.match(scheme):
        # Never the link itself: a sign-in link carries its token.
        raise Fail("That isn't a link this cellar opens", (scheme or "?") + ":")
    if scheme not in url_protocols(cfg):
        raise Fail("No program in this cellar opens %s: links" % scheme)
    scrub_url_logs(cfg)
    try:
        license_log(cfg, "giriş bağlantısı geldi (%s, FL açık: %s)" % (scheme, "evet" if any(
            is_fl(q["name"]) for q in wine_processes(cfg, apps_only=True)) else "hayır"))
    except Exception:  # noqa: BLE001 - a note for the report only
        pass
    p, log = launch(cfg, ["start", url], HOME, "url-" + scheme, wrap=False, shown=["start", scheme + ":<gizli>"])
    return {"pid": p.pid, "log": log, "scheme": scheme}


TOOLS = {
    "winecfg": ["winecfg"], "regedit": ["regedit"], "taskmgr": ["taskmgr"], "control": ["control"],
    "explorer": ["explorer"], "cmd": ["wineconsole", "cmd"], "uninstaller": ["uninstaller"],
    "notepad": ["notepad"],
}


def cmd_tool(a):
    cfg = load_cellar(a.get("cellar"))
    t = a.get("tool")
    if t not in TOOLS:
        raise Fail("Unknown tool", str(t))
    p, log = launch(cfg, TOOLS[t], cfg["prefix"], t, wrap=False)
    return {"pid": p.pid, "log": log}


def cmd_install(a):
    """Run an installer and wait for it; report the programs it added."""
    cfg = load_cellar(a.get("cellar"))
    path = os.path.expanduser(a.get("file") or "")
    if not os.path.isfile(path):
        raise Fail("That file doesn't exist", path)
    before = {p["exe"].lower() for p in merged_programs(cfg)}
    snap = None
    if a.get("snapshot", True):
        step("Saving the registry first", progress=0.05)
        snap = take_snapshot(cfg, "Before " + os.path.basename(path), auto=True)["id"]
    argv, cwd, label = target_argv(cfg, path)
    step("The installer is running", progress=0.2, waiting=True)
    p, log = launch(cfg, argv, cwd, "install-" + label, wrap=False)
    p.wait()
    step("Looking for new programs", progress=0.9)
    # Installers often start a helper and quit; give it a moment.
    for _ in range(20):
        if not [q for q in wine_processes(cfg, apps_only=True) if "msiexec" in q["name"].lower() or "setup" in q["name"].lower()]:
            break
        time.sleep(1)
    cfg = load_cellar(cfg["id"])
    added = [p for p in merged_programs(cfg) if p["exe"].lower() not in before]
    main = pick_main(added)
    sync_url_handlers(cfg)
    if main and a.get("pin", True):
        remember_program(cfg, main, pinned=True)
        main["pinned"] = True
    return {"exit": p.returncode, "log": log, "added": added, "main": main["id"] if main else "",
            "snapshot": snap}


def pick_main(progs):
    """The program an installer was for: FL64 over FL, 64-bit over 32."""
    if not progs:
        return None

    def score(p):
        n = os.path.basename(p["exe"]).lower()
        s = 0
        if n.startswith("fl64"):
            s += 10
        if "64" in n or "x64" in p["exe"].lower():
            s += 2
        if p.get("source") == "menu":
            s += 1
        return (s, -len(p["name"]))

    return sorted(progs, key=score, reverse=True)[0]


# =============================================================== settings

def read_settings(cfg):
    prefix = cfg["prefix"]
    user = load_hive(os.path.join(prefix, "user.reg"))
    system = load_hive(os.path.join(prefix, "system.reg"))
    winver = user.value("Software\\Wine", "Version") or ""
    if not winver:
        product = system.value("Software\\Microsoft\\Windows NT\\CurrentVersion", "ProductName") or ""
        build = system.value("Software\\Microsoft\\Windows NT\\CurrentVersion", "CurrentBuildNumber") or ""
        if "11" in product or (build.isdigit() and int(build) >= 22000):
            winver = "win11"
        elif "10" in product:
            winver = "win10"
        elif "8.1" in product:
            winver = "win81"
        elif "7" in product:
            winver = "win7"
        elif "XP" in product:
            winver = "winxp"
    overrides = {}
    k = user.get("Software\\Wine\\DllOverrides")
    if k:
        for name, t, data in k[1].values():
            overrides[name] = data
    dpi = user.value("Control Panel\\Desktop", "LogPixels") or 96
    graphics = str(user.value("Software\\Wine\\Drivers", "Graphics") or "")
    return {"winver": winver or "win10", "audio": user.value("Software\\Wine\\Drivers", "Audio") or "",
            "graphics": "wayland" if graphics.lower().startswith("wayland") else "x11",
            "dpi": dpi if isinstance(dpi, int) else 96, "overrides": overrides,
            "crashDialog": user.value("Software\\Wine\\WineDbg", "ShowCrashDialog") != 0,
            "smoothing": user.value("Control Panel\\Desktop", "FontSmoothing") == "2",
            "options": cfg.get("options", {}), "env": cfg.get("env", {}), "runner": cfg.get("runner"),
            "mounts": list_mounts(cfg)}


def cmd_settings(a):
    cfg = load_cellar(a.get("cellar"))
    return {"settings": read_settings(cfg)}


def cmd_info(a):
    cfg = load_cellar(a.get("cellar"))
    s = cellar_summary(cfg["id"])
    s["settings"] = read_settings(cfg)
    return {"cellar": s}


def cmd_set(a):
    cfg = load_cellar(a.get("cellar"))
    key, value = a.get("key"), a.get("value")
    hkcu = "HKEY_CURRENT_USER"
    if key == "winver":
        if value not in WINVERS:
            raise Fail("Unknown Windows version", str(value))
        run_wine(cfg, ["winecfg", "-v", value], timeout=120)
        wineserver_wait(cfg, timeout=30)
    elif key == "audio":
        apply_reg(cfg, [{"key": hkcu + "\\Software\\Wine\\Drivers", "values": [
            {"name": "Audio", "delete": not value, "type": "REG_SZ", "data": value or ""}]}])
    elif key == "graphics":
        if value not in ("x11", "wayland"):
            raise Fail("Unknown window system", str(value))
        # Wine's Wayland driver draws see-through windows (FL Studio's
        # splash) and places clicks itself; X11 goes through XWayland.
        wineserver_kill(cfg)
        apply_reg(cfg, [{"key": hkcu + "\\Software\\Wine\\Drivers", "values": [
            {"name": "Graphics", "delete": value == "x11", "type": "REG_SZ", "data": "wayland,x11"}]}])
    elif key == "dpi":
        apply_reg(cfg, [{"key": hkcu + "\\Control Panel\\Desktop", "values": [
            {"name": "LogPixels", "type": "REG_DWORD", "data": max(48, min(480, int(value)))}]}])
    elif key == "crashDialog":
        apply_reg(cfg, [{"key": hkcu + "\\Software\\Wine\\WineDbg", "values": [
            {"name": "ShowCrashDialog", "type": "REG_DWORD", "data": 1 if value else 0}]}])
    elif key == "smoothing":
        vals = TEMPLATES["general"] if value else {}
        entries = template_values(vals)[2:] if value else [{"key": hkcu + "\\Control Panel\\Desktop", "values": [
            {"name": "FontSmoothing", "type": "REG_SZ", "data": "0"}]}]
        apply_reg(cfg, entries)
    elif key == "override":
        dll = (value or {}).get("dll", "").strip()
        mode = (value or {}).get("mode", "")
        if not re.match(r"^[A-Za-z0-9_.+-]+$", dll):
            raise Fail("That isn't a DLL name")
        modes = {"native,builtin": "native,builtin", "builtin,native": "builtin,native", "native": "native",
                 "builtin": "builtin", "disabled": "", "": None}
        if mode not in modes:
            raise Fail("Unknown override", mode)
        v = {"name": dll, "type": "REG_SZ", "data": modes[mode] or ""}
        if modes[mode] is None:
            v = {"name": dll, "delete": True}
        apply_reg(cfg, [{"key": hkcu + "\\Software\\Wine\\DllOverrides", "values": [v]}])
    elif key == "runner":
        r = [x for x in detect_runners() if x["id"] == value]
        if not r:
            raise Fail("That Wine version is gone", str(value))
        wineserver_kill(cfg)
        cfg["runner"] = value
        save_cellar(cfg)
    elif key == "env":
        if not isinstance(value, dict):
            raise Fail("Environment is NAME=value pairs")
        cfg["env"] = {k: str(v) for k, v in value.items() if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", k)}
        save_cellar(cfg)
    elif key in ("debug", "esync", "fsync", "gamemode", "mangohud", "virtualDesktop", "dxvkHud", "skipMonoGecko",
                 "showBlank", "noWindowSync", "noUrlHandlers", "keepShapes", "keepAdapters"):
        if key == "debug" and value not in DEBUG_LEVELS:
            raise Fail("Unknown log level", str(value))
        if key == "virtualDesktop" and value and not re.match(r"^\d{3,5}x\d{3,5}$", str(value)):
            raise Fail("A size like 1920x1080")
        cfg["options"][key] = value
        save_cellar(cfg)
        if key == "noUrlHandlers":
            sync_url_handlers(cfg)
    elif key in ("color", "notes"):
        cfg[key] = str(value)[:2000]
        save_cellar(cfg)
    else:
        raise Fail("Unknown setting", str(key))
    return {"settings": read_settings(load_cellar(cfg["id"]))}


# ============================================================= components

CURATED = [
    {"verb": "corefonts", "label": "Microsoft core fonts", "why": "Arial, Times, Verdana…: fixes odd text in many programs"},
    {"verb": "tahoma", "label": "Tahoma", "why": "the font older Windows programs expect"},
    {"verb": "vcrun2022", "label": "Visual C++ 2015–2022", "why": "needed by most modern programs and plugins"},
    {"verb": "dxvk", "label": "DXVK", "why": "Direct3D 9–11 on Vulkan: faster, fewer glitches"},
    {"verb": "vkd3d", "label": "VKD3D-Proton", "why": "Direct3D 12 on Vulkan"},
    {"verb": "d3dcompiler_47", "label": "D3D compiler 47", "why": "shaders for some plugins and games"},
    {"verb": "gdiplus", "label": "GDI+", "why": "drawing for older interfaces"},
    {"verb": "dotnet48", "label": ".NET Framework 4.8", "why": "for .NET programs; slow to install"},
    {"verb": "msxml6", "label": "MSXML 6", "why": "XML for some installers"},
    {"verb": "xact", "label": "XAudio / XACT", "why": "sound for some games"},
]


def installed_verbs(cfg):
    try:
        with open(os.path.join(cfg["prefix"], "winetricks.log"), encoding="utf-8", errors="replace") as f:
            return {line.strip() for line in f if line.strip() and not line.startswith("#")}
    except OSError:
        return set()


def cellar_lock(cfg):
    """One install at a time in a cellar: winetricks waits for every Wine
    program in the prefix, so two at once wait for each other."""
    import fcntl
    f = open(os.path.join(cellar_dir(cfg["id"]), ".lock"), "w")
    try:
        fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        step("Waiting for the other install in this cellar", waiting=True)
        fcntl.flock(f, fcntl.LOCK_EX)
    return f


def winetricks_step(text):
    """What winetricks is doing, from the end of its log, in a few words."""
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    for line in reversed(lines[-40:]):
        if "This will hang until all wine processes" in line:
            return "Waiting for Wine to finish"
        if re.match(r"^Executing (cabextract|7z|unzip|tar)\b", line):
            return "Unpacking"
        if line.startswith("Executing ") and re.search(r"(^|[\s/])wine(64)?\s", line[10:]):
            return "Running its installer"
        if line.startswith("Downloading "):
            return "Downloading"
    return ""


def winetricks_percent(text):
    """The download's percentage from wget's or curl's last line, or None."""
    for line in reversed(text.splitlines()[-5:]):
        found = re.findall(r"(\d{1,3})(?:\.\d)?%", line)
        if found:
            n = int(found[-1])
            return n if 0 <= n <= 100 else None
    return None


def stop_background(cfg):
    """Stop leftover services and updaters (see BACKGROUND_EXE) when no
    program of the cellar runs; returns their names."""
    if wine_processes(cfg, apps_only=True):
        return []
    names = []
    for p in wine_processes(cfg):
        if p.get("background"):
            try:
                os.kill(p["pid"], signal.SIGTERM)
                names.append(p["name"])
            except OSError:
                pass
    return names


def winetricks(cfg, verb, snapshot=False):
    if not which("winetricks"):
        raise Fail("winetricks is not installed", "pacman -S winetricks")
    if not re.match(r"^[a-z0-9_.=-]+$", verb):
        raise Fail("Unknown component", verb)
    apps = wine_processes(cfg, apps_only=True)
    if apps:
        names = sorted({p["name"] for p in apps}, key=str.lower)
        raise Fail("Close the programs running in this cellar first", ", ".join(names), busy=names)
    stop_background(cfg)
    lock = cellar_lock(cfg)
    if snapshot:
        take_snapshot(cfg, "Before " + verb, auto=True)
    os.makedirs(LOGS, exist_ok=True)
    log_path = os.path.join(LOGS, "%s-winetricks-%s.log" % (cfg["id"], verb))
    env = wine_env(cfg)
    env["WINETRICKS_LATEST_VERSION_CHECK"] = "disabled"
    with open(log_path, "w", encoding="utf-8") as log:
        p = subprocess.Popen(["winetricks", "--unattended", verb], env=env, stdout=log, stderr=subprocess.STDOUT,
                             stdin=subprocess.DEVNULL, start_new_session=True)

    def stop(*_):
        try:
            os.killpg(p.pid, signal.SIGTERM)
        except OSError:
            pass
        raise KeyboardInterrupt

    old = signal.signal(signal.SIGTERM, stop)
    last = None
    deadline = time.time() + 3600
    try:
        while p.poll() is None:
            time.sleep(0.5)
            try:
                with open(log_path, encoding="utf-8", errors="replace") as f:
                    f.seek(max(0, os.path.getsize(log_path) - 8192))
                    text = f.read()
            except OSError:
                text = ""
            what = winetricks_step(text)
            pct = winetricks_percent(text) if what == "Downloading" else None
            if what == "Waiting for Wine to finish":
                others = [q["name"] for q in wine_processes(cfg, apps_only=True)]
                if not others:
                    stop_background(cfg)
                if others:
                    what = "Waiting for %s to close" % ", ".join(sorted(set(others), key=str.lower))
            now = (what, pct)
            if what and now != last:
                extra = {"verb": verb}
                if pct is not None:
                    extra["progress"] = pct / 100.0
                step(what, **extra)
                last = now
            if time.time() > deadline:
                os.killpg(p.pid, signal.SIGTERM)
                return False
    finally:
        signal.signal(signal.SIGTERM, old)
        lock.close()
    return p.returncode == 0


def cmd_components(a):
    cfg = load_cellar(a.get("cellar"))
    have = installed_verbs(cfg)
    return {"components": [dict(c, installed=c["verb"] in have) for c in CURATED],
            "installed": sorted(have), "winetricks": bool(which("winetricks"))}


def cmd_component(a):
    cfg = load_cellar(a.get("cellar"))
    verb = a.get("verb", "")
    step("Installing %s" % verb, verb=verb, waiting=True)
    ok = winetricks(cfg, verb, snapshot=True)
    if not ok:
        raise Fail("winetricks couldn't install it", os.path.join(LOGS, "%s-winetricks-%s.log" % (cfg["id"], verb)))
    return {"verb": verb}


# =============================================================== registry

def pending_file(cfg):
    return os.path.join(CACHE_DIR, "pending", cfg["id"] + ".json")


def record_pending(cfg, entries):
    """Edits a running Wine holds in memory: it writes the hive file only
    every 30 seconds or when it quits, so until then reads see them here."""
    now = time.time_ns()
    mtimes = []
    for h in HIVES:
        try:
            mtimes.append(os.stat(os.path.join(cfg["prefix"], h)).st_mtime_ns)
        except OSError:
            pass
    oldest = min(mtimes) if mtimes else 0
    batches = [b for b in read_json(pending_file(cfg), []) or [] if isinstance(b, dict) and b.get("t", 0) > oldest]
    batches.append({"t": now, "entries": entries})
    os.makedirs(os.path.dirname(pending_file(cfg)), exist_ok=True)
    write_json(pending_file(cfg), batches[-200:])


def overlay_pending(cfg, root, path, hive):
    """The hive with the edits Wine hasn't written to its file yet."""
    batches = read_json(pending_file(cfg), []) or []
    if not batches:
        return hive
    try:
        mtime = os.stat(path).st_mtime_ns
    except OSError:
        mtime = 0
    fname = ROOTS[root][0]
    for b in batches:
        if not isinstance(b, dict) or b.get("t", 0) <= mtime:
            continue
        for e in b.get("entries", []):
            try:
                eroot, esub = split_key(e["key"])
            except (Fail, KeyError, TypeError):
                continue
            if ROOTS[eroot][0] != fname:
                continue
            _, inner = hive_path("", eroot, esub)
            if e.get("delete"):
                hive.remove(inner)
                continue
            k = hive.key(inner)
            for v in e.get("values", []):
                if v.get("delete"):
                    k[1].pop(v["name"].lower(), None)
                else:
                    t = TYPE_BY_NAME.get(v.get("type"))
                    if t is None:
                        m = re.match(r"^REG_(\d+)$", str(v.get("type")))
                        t = int(m.group(1)) if m else REG_SZ
                    k[1][v["name"].lower()] = (v["name"], t, v.get("data"))
    return hive


def _hive_for(cfg, full):
    root, sub = split_key(full)
    path, inner = hive_path(cfg["prefix"], root, sub)
    return root, sub, overlay_pending(cfg, root, path, load_hive(path)), inner


def cmd_reg_children(a):
    cfg = load_cellar(a.get("cellar"))
    full = canon_key(a.get("key") or "") if a.get("key") else ""
    if not full:
        return {"key": "", "keys": [{"name": r, "children": True} for r in ROOTS], "values": []}
    root, sub, hive, inner = _hive_for(cfg, full)
    keys = []
    for n in hive.subkeys(inner):
        child = (inner + "\\" + n) if inner else n
        keys.append({"name": n, "children": bool(hive.children.get(child.lower()))})
    k = hive.get(inner) if inner else None
    if inner and not k and not keys:
        raise Fail("That key doesn't exist", full)
    return {"key": full, "keys": keys, "values": present_values(k[1]) if k else [],
            "live": bool(wine_processes(cfg))}


def _match_text(data, q):
    if isinstance(data, list):
        return any(q in str(x).lower() for x in data)
    return q in str(data).lower()


def cmd_reg_search(a):
    cfg = load_cellar(a.get("cellar"))
    q = (a.get("query") or "").strip().lower()
    if len(q) < 2:
        return {"results": []}
    limit = int(a.get("limit") or 200)
    out = []
    for root in ("HKEY_CURRENT_USER", "HKEY_LOCAL_MACHINE"):
        path, _ = hive_path(cfg["prefix"], root, "")
        hive = overlay_pending(cfg, root, path, load_hive(path))
        for low, (kpath, vals) in hive.keys.items():
            full = root + "\\" + kpath
            if q in kpath.lower().rsplit("\\", 1)[-1]:
                out.append({"key": full, "name": None})
            for name, t, data in vals.values():
                if q in name.lower() or (t in (REG_SZ, REG_EXPAND_SZ, REG_MULTI_SZ) and _match_text(data, q)):
                    out.append({"key": full, "name": name, "type": TYPE_NAMES.get(t, ""), "data": data})
            if len(out) >= limit:
                return {"results": out[:limit], "more": True}
    return {"results": out, "more": False}


def auto_snapshot(cfg):
    """One automatic snapshot before edits, at most every 10 minutes."""
    snaps = list_snapshots(cfg)
    recent = [s for s in snaps if s.get("auto") and time.time() - s["time"] < 600]
    if not recent:
        take_snapshot(cfg, "Before editing", auto=True)


def _verify(cfg, full, name, expect_present=True):
    root, sub, hive, inner = _hive_for(cfg, full)
    k = hive.get(inner)
    if name is None:
        return (k is not None) == expect_present
    present = bool(k and name.lower() in k[1])
    return present == expect_present


def cmd_reg_set(a):
    cfg = load_cellar(a.get("cellar"))
    full = canon_key(a.get("key") or "") if a.get("key") else ""
    split_key(full)
    name = a.get("name", "")
    vtype = a.get("type") or "REG_SZ"
    if vtype not in TYPE_BY_NAME:
        raise Fail("Unknown value type", vtype)
    encode_value(TYPE_BY_NAME[vtype], a.get("data", ""))  # check before writing
    auto_snapshot(cfg)
    apply_reg(cfg, [{"key": full, "values": [{"name": name, "type": vtype, "data": a.get("data", "")}]}])
    live = bool(wine_processes(cfg))
    if not live and not _verify(cfg, full, name):
        raise Fail("Wine didn't save the value")
    return {"key": full, "name": name, "live": live}


def cmd_reg_delete(a):
    cfg = load_cellar(a.get("cellar"))
    full = canon_key(a.get("key") or "") if a.get("key") else ""
    root, sub = split_key(full)
    if not sub:
        raise Fail("Root keys can't be deleted")
    name = a.get("name")
    auto_snapshot(cfg)
    if name is None:
        apply_reg(cfg, [{"key": full, "delete": True}])
    else:
        apply_reg(cfg, [{"key": full, "values": [{"name": name, "delete": True}]}])
    live = bool(wine_processes(cfg))
    if not live and not _verify(cfg, full, name, expect_present=False):
        raise Fail("Wine didn't delete it")
    return {"key": full, "live": live}


def cmd_reg_add_key(a):
    cfg = load_cellar(a.get("cellar"))
    full = canon_key(a.get("key") or "") if a.get("key") else ""
    root, sub = split_key(full)
    if not sub:
        raise Fail("Give the key a name")
    auto_snapshot(cfg)
    apply_reg(cfg, [{"key": full, "values": []}])
    return {"key": full}


def preview_reg(cfg, entries):
    out = []
    for e in entries:
        root, sub, hive, inner = _hive_for(cfg, e["key"])
        k = hive.get(inner)
        item = {"key": e["key"], "delete": e["delete"], "exists": k is not None, "values": []}
        for v in e["values"]:
            old = k[1].get(v["name"].lower()) if k else None
            if v.get("delete"):
                status = "delete" if old else "absent"
            elif old is None:
                status = "new"
            elif TYPE_NAMES.get(old[1]) == v["type"] and old[2] == v["data"]:
                status = "same"
            else:
                status = "changed"
            item["values"].append(dict(v, status=status, old=old[2] if old else None,
                                       oldType=TYPE_NAMES.get(old[1]) if old else None))
        out.append(item)
    return out


def cmd_reg_preview(a):
    cfg = load_cellar(a.get("cellar"))
    path = os.path.expanduser(a.get("file") or "")
    try:
        with open(path, "rb") as f:
            raw = f.read(32 * 1024 * 1024)
    except OSError:
        raise Fail("That file doesn't exist", path)
    entries = parse_reg_file(decode_reg_file(raw))
    items = preview_reg(cfg, entries)
    counts = {"new": 0, "changed": 0, "same": 0, "delete": 0, "keys": len(items)}
    for it in items:
        for v in it["values"]:
            if v["status"] in counts:
                counts[v["status"]] += 1
        if it["delete"]:
            counts["delete"] += 1
    fl = any("\\image-line\\registrations" in it["key"].lower() for it in items)
    return {"file": path, "items": items[:400], "counts": counts, "more": len(items) > 400, "flLicense": fl}


def cmd_reg_import(a):
    cfg = load_cellar(a.get("cellar"))
    path = os.path.expanduser(a.get("file") or "")
    if not os.path.isfile(path):
        raise Fail("That file doesn't exist", path)
    with open(path, "rb") as f:
        entries = parse_reg_file(decode_reg_file(f.read()))
    step("Saving the registry first", progress=0.2)
    snap = take_snapshot(cfg, "Before " + os.path.basename(path), auto=True)
    step("Importing", progress=0.5)
    # Our own writer: one known encoding, and values we parsed and checked.
    apply_reg(cfg, entries)
    live = bool(wine_processes(cfg))
    missing = 0
    if not live:
        for e in entries:
            if e["delete"]:
                continue
            for v in e["values"]:
                if not _verify(cfg, e["key"], v["name"], expect_present=not v.get("delete")):
                    missing += 1
    return {"file": path, "snapshot": snap["id"], "keys": len(entries), "missing": missing, "live": live}


def cmd_reg_export(a):
    cfg = load_cellar(a.get("cellar"))
    full = canon_key(a.get("key") or "") if a.get("key") else ""
    root, sub, hive, inner = _hive_for(cfg, full)
    dest = os.path.expanduser(a.get("file") or "")
    if not dest:
        name = slug(full.rsplit("\\", 1)[-1], "key")
        dest = os.path.join(HOME, "%s-%s.reg" % (cfg["id"], name))
    entries = []
    stack = [inner]
    while stack:
        cur = stack.pop()
        k = hive.get(cur)
        shown = root + ("\\" + cur[len(ROOTS[root][1]):].lstrip("\\") if ROOTS[root][1] else ("\\" + cur if cur else ""))
        vals = []
        if k:
            for name, t, data in sorted(k[1].values(), key=lambda v: v[0].lower()):
                vals.append({"name": name, "type": TYPE_NAMES.get(t, "REG_BINARY"), "data": data if t in (
                    REG_SZ, REG_EXPAND_SZ, REG_MULTI_SZ, REG_DWORD, REG_QWORD) else data.replace(" ", "") if isinstance(data, str) else data})
        entries.append({"key": shown, "values": vals})
        for n in reversed(hive.subkeys(cur)):
            stack.append((cur + "\\" + n) if cur else n)
    entries.sort(key=lambda e: e["key"].lower())
    text = build_reg(entries)
    with open(dest, "wb") as f:
        f.write(b"\xff\xfe" + text.encode("utf-16-le"))
    return {"file": dest, "keys": len(entries)}


def _norm(s):
    return re.sub(r"[^a-z0-9]", "", (s or "").lower())


def cmd_program_keys(a):
    """Keys that belong to a program: its vendor and product folders under
    Software, its uninstall entry, App Paths."""
    cfg = load_cellar(a.get("cellar"))
    prog = find_program(cfg, a.get("program"))
    exe_name = os.path.basename(prog["exe"])
    tokens = set()
    for t in (prog.get("publisher"), prog.get("name")):
        if t and len(_norm(t)) >= 3:
            tokens.add(_norm(t))
    # Folders between Program Files and the exe: "Image-Line", "FL Studio 2024".
    win = prog.get("winPath", "")
    parts = win.split("\\")
    for i, p in enumerate(parts):
        if p.lower().startswith("program files"):
            for q in parts[i + 1:-1]:
                if len(_norm(q)) >= 3:
                    tokens.add(_norm(q))
            break
    words = {_norm(w) for t in (prog.get("name"),) if t for w in re.split(r"\s+", t) if len(_norm(w)) >= 4}
    found = []

    def add(full, why):
        if full not in [f["key"] for f in found]:
            found.append({"key": full, "why": why})

    for root, fname, bases in (("HKEY_CURRENT_USER", "user.reg", ["Software"]),
                               ("HKEY_LOCAL_MACHINE", "system.reg", ["Software", "Software\\Wow6432Node"])):
        hive = load_hive(os.path.join(cfg["prefix"], fname))
        for base in bases:
            for vendor in hive.subkeys(base):
                nv = _norm(vendor)
                if nv in ("wine", "microsoft", "classes", "policies", "clients", "wow6432node", "registeredapplications"):
                    continue
                vpath = base + "\\" + vendor
                if nv in tokens or any(t.startswith(nv) and len(nv) >= 4 for t in tokens):
                    add(root + "\\" + vpath, "vendor")
                    continue
                for product in hive.subkeys(vpath):
                    npd = _norm(product)
                    if npd in tokens or (npd and npd in words) or any(len(npd) >= 4 and npd in t for t in tokens):
                        add(root + "\\" + vpath + "\\" + product, "product")
        app_paths = "Software\\Microsoft\\Windows\\CurrentVersion\\App Paths\\" + exe_name
        if root == "HKEY_LOCAL_MACHINE" and hive.get(app_paths):
            add(root + "\\" + hive.get(app_paths)[0], "app path")
    if prog.get("uninstallKey"):
        add(prog["uninstallKey"], "uninstall")
    for f in found:
        root, sub, hive, inner = _hive_for(cfg, f["key"])
        k = hive.get(inner)
        f["values"] = len(k[1]) if k else 0
        f["subkeys"] = len(hive.subkeys(inner))
    return {"program": prog["id"], "keys": found}


# ============================================================== snapshots

HIVES = ("system.reg", "user.reg", "userdef.reg")


def snaps_dir(cfg):
    return os.path.join(cellar_dir(cfg["id"]), "snapshots")


def list_snapshots(cfg):
    d = snaps_dir(cfg)
    out = []
    if os.path.isdir(d):
        for n in os.listdir(d):
            meta = read_json(os.path.join(d, n, "meta.json"))
            if meta:
                meta["id"] = n
                out.append(meta)
    out.sort(key=lambda s: s["time"], reverse=True)
    return out


def take_snapshot(cfg, label, auto=False):
    if not wine_processes(cfg, apps_only=True):
        wineserver_wait(cfg, timeout=15)
    sid = time.strftime("%Y%m%d-%H%M%S") + "-" + short_hash(str(time.time()))[:4]
    d = os.path.join(snaps_dir(cfg), sid)
    os.makedirs(d)
    size = 0
    for h in HIVES:
        src = os.path.join(cfg["prefix"], h)
        if os.path.exists(src):
            shutil.copy2(src, os.path.join(d, h))
            size += os.path.getsize(src)
    meta = {"label": label[:120], "time": int(time.time()), "auto": auto, "kind": "registry", "bytes": size}
    write_json(os.path.join(d, "meta.json"), meta)
    # Keep the newest 15 automatic ones.
    autos = [s for s in list_snapshots(cfg) if s.get("auto")]
    for old in autos[15:]:
        shutil.rmtree(os.path.join(snaps_dir(cfg), old["id"]), ignore_errors=True)
    meta["id"] = sid
    return meta


def cmd_snapshots(a):
    cfg = load_cellar(a.get("cellar"))
    backups = []
    if os.path.isdir(BACKUPS):
        for n in sorted(os.listdir(BACKUPS), reverse=True):
            if n.startswith(cfg["id"] + "--") and (n.endswith(".tar.zst") or n.endswith(".tar.gz")):
                p = os.path.join(BACKUPS, n)
                backups.append({"id": n, "bytes": os.path.getsize(p), "time": int(os.path.getmtime(p))})
    return {"snapshots": list_snapshots(cfg), "backups": backups}


def cmd_snapshot(a):
    cfg = load_cellar(a.get("cellar"))
    return {"snapshot": take_snapshot(cfg, a.get("label") or "Snapshot")}


def diff_hives(old, new, root, limit=500):
    """Keys added and removed, values added, changed and removed."""
    out = []
    for low, (path, vals) in new.keys.items():
        o = old.keys.get(low)
        if o is None:
            if vals or not new.children.get(low):
                out.append({"op": "key-added", "key": root + "\\" + path})
            for name, t, data in vals.values():
                out.append({"op": "added", "key": root + "\\" + path, "name": name,
                            "type": TYPE_NAMES.get(t, ""), "data": data})
            continue
        for lname, (name, t, data) in vals.items():
            ov = o[1].get(lname)
            if ov is None:
                out.append({"op": "added", "key": root + "\\" + path, "name": name, "type": TYPE_NAMES.get(t, ""), "data": data})
            elif ov[1] != t or ov[2] != data:
                out.append({"op": "changed", "key": root + "\\" + path, "name": name, "type": TYPE_NAMES.get(t, ""),
                            "data": data, "old": ov[2]})
        for lname, (name, t, data) in o[1].items():
            if lname not in vals:
                out.append({"op": "removed", "key": root + "\\" + path, "name": name, "type": TYPE_NAMES.get(t, ""), "old": data})
    for low, (path, vals) in old.keys.items():
        if low not in new.keys:
            out.append({"op": "key-removed", "key": root + "\\" + path})
    noisy = re.compile(r"\\(Software\\Wine\\(MSHTML|Mono)|System\\CurrentControlSet\\Control\\(Session Manager\\Environment|Print)|"
                       r"Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\(MountPoints2|ComDlg32|RecentDocs)|"
                       r"Hardware\\|Software\\Microsoft\\Cryptography\\RNG|Software\\Wine\\Fonts|"
                       r"Software\\Microsoft\\Windows NT\\CurrentVersion\\Fonts)", re.I)
    out = [o for o in out if not noisy.search(o["key"])]
    out.sort(key=lambda o: (o["key"].lower(), o.get("name") or ""))
    return out[:limit], len(out)


def cmd_snapshot_diff(a):
    cfg = load_cellar(a.get("cellar"))
    sid = a.get("id") or ""
    d = os.path.join(snaps_dir(cfg), os.path.basename(sid))
    if not os.path.isdir(d):
        raise Fail("No such snapshot", sid)
    if not wine_processes(cfg, apps_only=True):
        wineserver_wait(cfg, timeout=15)
    changes = []
    total = 0
    for fname, root in (("user.reg", "HKEY_CURRENT_USER"), ("system.reg", "HKEY_LOCAL_MACHINE")):
        oldp = os.path.join(d, fname)
        if not os.path.exists(oldp):
            continue
        with open(oldp, encoding="utf-8", errors="replace") as f:
            old = parse_hive(f.read())
        new = load_hive(os.path.join(cfg["prefix"], fname))
        part, n = diff_hives(old, new, root)
        changes += part
        total += n
    counts = {}
    for c in changes:
        counts[c["op"]] = counts.get(c["op"], 0) + 1
    return {"id": sid, "changes": changes[:600], "total": total, "counts": counts}


def cmd_snapshot_restore(a):
    cfg = load_cellar(a.get("cellar"))
    sid = os.path.basename(a.get("id") or "")
    d = os.path.join(snaps_dir(cfg), sid)
    if not os.path.isdir(d):
        raise Fail("No such snapshot", sid)
    if wine_processes(cfg, apps_only=True):
        raise Fail("Close the cellar's programs first")
    wineserver_kill(cfg)
    wineserver_wait(cfg, timeout=15)
    before = take_snapshot(cfg, "Before restoring", auto=True)
    for h in HIVES:
        src = os.path.join(d, h)
        if os.path.exists(src):
            shutil.copy2(src, os.path.join(cfg["prefix"], h))
    return {"restored": sid, "undo": before["id"]}


def cmd_snapshot_delete(a):
    cfg = load_cellar(a.get("cellar"))
    sid = os.path.basename(a.get("id") or "")
    d = os.path.join(snaps_dir(cfg), sid)
    if not sid or not os.path.isdir(d):
        raise Fail("No such snapshot", sid)
    shutil.rmtree(d)
    return {"deleted": sid}


def cmd_backup(a):
    cfg = load_cellar(a.get("cellar"))
    if wine_processes(cfg, apps_only=True):
        raise Fail("Close the cellar's programs first")
    wineserver_wait(cfg, timeout=15)
    os.makedirs(BACKUPS, exist_ok=True)
    zstd = which("zstd")
    name = "%s--%s.tar.%s" % (cfg["id"], time.strftime("%Y%m%d-%H%M%S"), "zst" if zstd else "gz")
    dest = os.path.join(BACKUPS, name)
    step("Packing the prefix", progress=0.1, waiting=True)
    parent, base = os.path.split(cfg["prefix"].rstrip("/"))
    if zstd:
        cmd = ["tar", "--zstd", "-cf", dest + ".part", "-C", parent, base]
    else:
        cmd = ["tar", "-czf", dest + ".part", "-C", parent, base]
    p = subprocess.run(cmd, capture_output=True, text=True)
    if p.returncode != 0:
        try:
            os.unlink(dest + ".part")
        except OSError:
            pass
        raise Fail("The backup failed", p.stderr[-300:])
    os.replace(dest + ".part", dest)
    return {"backup": name, "bytes": os.path.getsize(dest)}


def cmd_backup_restore(a):
    cfg = load_cellar(a.get("cellar"))
    name = os.path.basename(a.get("id") or "")
    src = os.path.join(BACKUPS, name)
    if not name.startswith(cfg["id"] + "--") or not os.path.isfile(src):
        raise Fail("No such backup", name)
    if wine_processes(cfg, apps_only=True):
        raise Fail("Close the cellar's programs first")
    wineserver_kill(cfg)
    parent, base = os.path.split(cfg["prefix"].rstrip("/"))
    tmp = tempfile.mkdtemp(prefix=".restore-", dir=parent)
    step("Unpacking", progress=0.2, waiting=True)
    flag = "--zstd" if name.endswith(".zst") else "-z"
    p = subprocess.run(["tar", flag, "-xf", src, "-C", tmp, "--no-same-owner"], capture_output=True, text=True)
    restored = os.path.join(tmp, base)
    if p.returncode != 0 or not os.path.isdir(restored):
        shutil.rmtree(tmp, ignore_errors=True)
        raise Fail("The backup couldn't be unpacked", p.stderr[-300:])
    old = cfg["prefix"].rstrip("/") + ".old"
    shutil.rmtree(old, ignore_errors=True)
    os.rename(cfg["prefix"], old)
    os.rename(restored, cfg["prefix"])
    shutil.rmtree(tmp, ignore_errors=True)
    shutil.rmtree(old, ignore_errors=True)
    return {"restored": name}


# ================================================================= mounts

def list_mounts(cfg):
    d = os.path.join(cfg["prefix"], "dosdevices")
    out = []
    try:
        for n in sorted(os.listdir(d)):
            if len(n) == 2 and n[1] == ":":
                p = os.path.join(d, n)
                out.append({"letter": n[0].upper(), "path": os.path.realpath(p),
                            "fixed": n in ("c:", "z:"), "ok": os.path.exists(p)})
    except OSError:
        pass
    return out


def cmd_mounts(a):
    return {"mounts": list_mounts(load_cellar(a.get("cellar")))}


def cmd_mount(a):
    cfg = load_cellar(a.get("cellar"))
    letter = (a.get("letter") or "").lower()
    path = os.path.expanduser(a.get("path") or "")
    if not re.match(r"^[d-y]$", letter):
        raise Fail("Pick a drive letter from D to Y")
    if not os.path.isdir(path):
        raise Fail("That folder doesn't exist", path)
    link = os.path.join(cfg["prefix"], "dosdevices", letter + ":")
    if os.path.lexists(link):
        raise Fail("That letter is taken")
    os.symlink(os.path.realpath(path), link)
    return {"mounts": list_mounts(cfg)}


def cmd_unmount(a):
    cfg = load_cellar(a.get("cellar"))
    letter = (a.get("letter") or "").lower()
    if not re.match(r"^[d-y]$", letter):
        raise Fail("C: and Z: stay")
    link = os.path.join(cfg["prefix"], "dosdevices", letter + ":")
    if not os.path.islink(link):
        raise Fail("That letter isn't used")
    os.unlink(link)
    return {"mounts": list_mounts(cfg)}


# ======================================================= runner downloads

SOURCES = {
    "kron4ek": {"repo": "Kron4ek/Wine-Builds", "label": "Wine (Kron4ek)",
                "asset": re.compile(r"^wine-[\w.\-]+-amd64\.tar\.xz$"), "sums": re.compile(r"sha256sums\.txt$", re.I)},
    "ge-proton": {"repo": "GloriousEggroll/proton-ge-custom", "label": "GE-Proton",
                  "asset": re.compile(r"^GE-Proton[\w.\-]+\.tar\.gz$"), "sums": re.compile(r"\.sha512sum$")},
}


def _get(url, timeout=30):
    req = urllib.request.Request(url, headers={"User-Agent": "sxm-cellar", "Accept": "application/vnd.github+json"})
    return urllib.request.urlopen(req, timeout=timeout)


def cmd_runner_releases(a):
    src = SOURCES.get(a.get("source") or "")
    if not src:
        raise Fail("Unknown source", str(a.get("source")))
    try:
        with _get("https://api.github.com/repos/%s/releases?per_page=12" % src["repo"]) as r:
            rel = json.loads(r.read().decode("utf-8"))
    except Exception as e:  # noqa: BLE001
        raise Fail("Couldn't reach GitHub", str(e)[:200])
    out = []
    have = {os.path.basename(r["bin"].rsplit("/bin", 1)[0]) for r in detect_runners() if r["kind"] == "custom"}
    for r in rel:
        for asset in r.get("assets", []):
            if src["asset"].match(asset["name"]):
                folder = re.sub(r"\.tar\.(xz|gz)$", "", asset["name"])
                out.append({"tag": r["tag_name"], "name": asset["name"], "bytes": asset.get("size", 0),
                            "installed": folder in have})
    return {"releases": out[:30]}


def _safe_members(tar, dest):
    dest = os.path.realpath(dest)
    for m in tar.getmembers():
        target = os.path.realpath(os.path.join(dest, m.name))
        if not (target == dest or target.startswith(dest + os.sep)):
            raise Fail("The archive has unsafe paths")
        if m.issym() or m.islnk():
            link = os.path.realpath(os.path.join(os.path.dirname(target), m.linkname))
            if m.islnk():
                link = os.path.realpath(os.path.join(dest, m.linkname))
            if not (link == dest or link.startswith(dest + os.sep)):
                raise Fail("The archive has unsafe links")
        if m.isdev():
            raise Fail("The archive has device files")
        yield m


def cmd_runner_install(a):
    src = SOURCES.get(a.get("source") or "")
    if not src:
        raise Fail("Unknown source", str(a.get("source")))
    tag = a.get("tag") or ""
    try:
        with _get("https://api.github.com/repos/%s/releases/tags/%s" % (src["repo"], urllib.request.quote(tag))) as r:
            rel = json.loads(r.read().decode("utf-8"))
    except Exception as e:  # noqa: BLE001
        raise Fail("Couldn't reach GitHub", str(e)[:200])
    assets = rel.get("assets", [])
    want = a.get("name")
    asset = next((x for x in assets if src["asset"].match(x["name"]) and (not want or x["name"] == want)), None)
    if not asset:
        raise Fail("That release has no Linux build")
    sums = next((x for x in assets if src["sums"].search(x["name"])), None)
    os.makedirs(RUNNERS, exist_ok=True)
    part = os.path.join(RUNNERS, ".download-" + asset["name"])
    h256, h512 = hashlib.sha256(), hashlib.sha512()
    total = asset.get("size", 0) or 1
    done = 0
    last = 0
    with _get(asset["browser_download_url"], timeout=60) as r, open(part, "wb") as f:
        while True:
            chunk = r.read(1 << 20)
            if not chunk:
                break
            f.write(chunk)
            h256.update(chunk)
            h512.update(chunk)
            done += len(chunk)
            if time.time() - last > 0.5:
                step("Downloading", progress=0.9 * done / total)
                last = time.time()
    verified = False
    if sums:
        with _get(sums["browser_download_url"]) as r:
            text = r.read().decode("utf-8", "replace")
        expect = None
        for line in text.splitlines():
            bits = line.split()
            if len(bits) >= 2 and bits[-1].lstrip("*").endswith(asset["name"]):
                expect = bits[0].lower()
            elif len(bits) == 1 and len(text.split()) <= 2:
                expect = bits[0].lower()
        got = h512.hexdigest() if expect and len(expect) == 128 else h256.hexdigest()
        if not expect or expect != got:
            os.unlink(part)
            raise Fail("The download's checksum doesn't match")
        verified = True
    step("Unpacking", progress=0.95)
    tmp = tempfile.mkdtemp(prefix=".unpack-", dir=RUNNERS)
    try:
        with tarfile.open(part) as tar:
            tar.extractall(tmp, members=_safe_members(tar, tmp))
        tops = os.listdir(tmp)
        if len(tops) != 1:
            raise Fail("Unexpected archive layout")
        final = os.path.join(RUNNERS, tops[0])
        if os.path.exists(final):
            shutil.rmtree(final)
        os.rename(os.path.join(tmp, tops[0]), final)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
        try:
            os.unlink(part)
        except OSError:
            pass
    r = _runner_from_dir(final, "custom", os.path.basename(final))
    if not r:
        raise Fail("No wine binary in the download")
    return {"runner": r["id"], "verified": verified}


def cmd_runner_remove(a):
    rid = a.get("runner") or ""
    if not rid.startswith("custom:"):
        raise Fail("Only downloaded Wine versions can be removed")
    d = os.path.join(RUNNERS, os.path.basename(rid.split(":", 1)[1]))
    if not os.path.isdir(d):
        raise Fail("That Wine version is gone", rid)
    shutil.rmtree(d)
    return {"removed": rid}


# =============================================================== dispatch


# ========================================================== blank windows

# FL Studio (a Delphi program) shows its hidden application window under
# Wine: a big, empty, untitled window, and closing it closes the program.
# It is moved out of sight to a special workspace instead.
BLANK_MIN = 400
BLANK_AFTER = 2.5
BLANK_WORKSPACE = "special:sxmcellar"


def hypr_clients():
    try:
        out = json.loads(_out(["hyprctl", "-j", "clients"]) or "[]")
    except ValueError:
        return None
    return [c for c in out if isinstance(c, dict)] if isinstance(out, list) else None


def shown_pids(clients, pids, exe=""):
    """Which of the program's runs have a window up. Wine windows usually
    carry their process's pid; when only the class matches, a single run
    owns it, and with several none can be told apart."""
    clients = clients or []
    direct = {c.get("pid") for c in clients} & set(pids)
    if direct:
        return sorted(direct)
    if exe and len(pids) == 1 and any(str(c.get("class") or "").lower() == exe.lower() for c in clients):
        return sorted(pids)
    return []


def blank_windows(clients, pids, exe=""):
    out = []
    for c in clients or []:
        size = c.get("size") or [0, 0]
        ws = str((c.get("workspace") or {}).get("name") or "")
        mine = c.get("pid") in pids or (exe and str(c.get("class") or "").lower() == exe.lower())
        if (mine and not str(c.get("title") or "").strip() and c.get("mapped", True)
                and len(size) == 2 and size[0] >= BLANK_MIN and size[1] >= BLANK_MIN
                and not ws.startswith("special:") and re.match(r"^0x[0-9a-fA-F]+$", str(c.get("address") or ""))):
            out.append(c)
    return out


def titled_hidden(clients, exe):
    """The program's windows on the hidden workspace that have a title by
    now: a window that opened untitled (and was put away when it opened)
    and turned out to be a real one."""
    out = []
    for c in clients or []:
        ws = str((c.get("workspace") or {}).get("name") or "")
        if (exe and str(c.get("class") or "").lower() == exe.lower() and ws == BLANK_WORKSPACE
                and str(c.get("title") or "").strip() and re.match(r"^0x[0-9a-fA-F]+$", str(c.get("address") or ""))):
            out.append(c)
    return out


def show_window(address):
    """Bring a window, by address, back to the workspace in view."""
    if not re.match(r"^0x[0-9a-fA-F]+$", str(address)):
        return False
    try:
        ws = json.loads(_out(["hyprctl", "-j", "activeworkspace"]) or "{}").get("id")
    except (ValueError, AttributeError):
        ws = None
    if not isinstance(ws, int):
        return False
    hypr = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config"), "hypr")
    if os.path.isfile(os.path.join(hypr, "hyprland.lua")):
        text = 'hl.dsp.window.move({ workspace = "%d", follow = false, window = "address:%s" })' % (ws, address)
    else:
        text = "movetoworkspacesilent %d,address:%s" % (ws, address)
    return bool(_out(["hyprctl", "dispatch", text]))


def hide_window(address):
    """Move a window, by address, to the special workspace without following it."""
    if not re.match(r"^0x[0-9a-fA-F]+$", str(address)):
        return False
    hypr = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config"), "hypr")
    if os.path.isfile(os.path.join(hypr, "hyprland.lua")):
        text = 'hl.dsp.window.move({ workspace = "%s", follow = false, window = "address:%s" })' % (
            BLANK_WORKSPACE, address)
    else:
        text = "movetoworkspacesilent %s,address:%s" % (BLANK_WORKSPACE, address)
    return bool(_out(["hyprctl", "dispatch", text]))


class HyprEvents:
    """Hyprland's event socket: which windows of a program just opened
    untitled, so a blank panel is put away the moment it maps instead of
    at the next look (a white flash). Without the socket, the watcher's
    regular look still finds them."""

    def __init__(self, path):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(2)
        self.sock.connect(path)
        self.sock.setblocking(False)
        self.buf = b""

    def wait(self, timeout, exe):
        """Wait up to timeout seconds; the addresses of the program's windows
        that opened with no title, as soon as there is one."""
        import select
        end = time.monotonic() + timeout
        found = set()
        while not found:
            left = end - time.monotonic()
            if left <= 0:
                break
            try:
                ready, _w, _x = select.select([self.sock], [], [], left)
            except (OSError, ValueError):
                time.sleep(max(0, left))
                break
            if not ready:
                break
            try:
                chunk = self.sock.recv(65536)
            except (BlockingIOError, InterruptedError):
                continue
            except OSError:
                chunk = b""
            if not chunk:
                # Hyprland went away: plain waiting from here.
                self.close()
                time.sleep(max(0, end - time.monotonic()))
                break
            self.buf += chunk
            *lines, self.buf = self.buf.split(b"\n")
            found |= opened_untitled(lines, exe)
        return found

    def alive(self):
        return self.sock.fileno() >= 0

    def close(self):
        try:
            self.sock.close()
        except OSError:
            pass


def opened_untitled(lines, exe):
    """openwindow>>ADDRESS,WORKSPACE,CLASS,TITLE lines for exe with no title."""
    out = set()
    for raw in lines:
        line = raw.decode("utf-8", "replace") if isinstance(raw, bytes) else str(raw)
        if not line.startswith("openwindow>>"):
            continue
        parts = line[len("openwindow>>"):].split(",", 3)
        if len(parts) == 4 and parts[2].lower() == (exe or "").lower() and not parts[3].strip() \
                and re.match(r"^(0x)?[0-9a-fA-F]+$", parts[0]):
            out.add(parts[0] if parts[0].startswith("0x") else "0x" + parts[0])
    return out


def hypr_events():
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    if not sig or "/" in sig:
        return None
    for base in (os.environ.get("XDG_RUNTIME_DIR") or "/run/user/%d" % os.getuid(), "/tmp"):
        path = os.path.join(base, "hypr", sig, ".socket2.sock")
        if os.path.exists(path):
            try:
                return HyprEvents(path)
            except OSError:
                return None
    return None


class XSync:
    """Tells Wine where its windows really are on XWayland.

    When Hyprland tiles a Wine window, or turns down a size Wine asked for,
    it does not always send the window the ConfigureNotify that X expects
    from a window manager. Wine then keeps the place and size it asked for,
    draws for one size while the window has another, and clicks land off
    the pointer, further the more the sizes differ. This sends that
    notification (as ICCCM asks a window manager to) with the window's real
    place and size, once it has stayed put for a moment. Wine ignores it
    when they already agree. Only top-level windows of .exe programs;
    menus and other override-redirect windows are placed by Wine itself."""

    def __init__(self):
        import ctypes
        import ctypes.util
        self.c = ctypes
        self.dpy = None
        if not os.environ.get("DISPLAY"):
            return
        name = ctypes.util.find_library("X11") or "libX11.so.6"
        try:
            x = self.x = ctypes.CDLL(name)
        except OSError:
            return
        x.XOpenDisplay.restype = ctypes.c_void_p
        x.XOpenDisplay.argtypes = [ctypes.c_char_p]
        x.XDefaultRootWindow.restype = ctypes.c_ulong
        x.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
        x.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(ctypes.c_ulong),
                                 ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)),
                                 ctypes.POINTER(ctypes.c_uint)]
        x.XGetClassHint.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_void_p]
        x.XGetWindowAttributes.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_void_p]
        x.XSendEvent.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_long, ctypes.c_void_p]
        x.XFree.argtypes = [ctypes.c_void_p]
        x.XFlush.argtypes = [ctypes.c_void_p]
        x.XSetErrorHandler.restype = ctypes.c_void_p
        x.XInternAtom.restype = ctypes.c_ulong
        x.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
        x.XGetAtomName.restype = ctypes.c_void_p
        x.XGetAtomName.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
        x.XFetchName.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(ctypes.c_void_p)]
        x.XGetWindowProperty.argtypes = [
            ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_long, ctypes.c_long, ctypes.c_int,
            ctypes.c_ulong, ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int),
            ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_void_p)]
        # A window can go away between two calls: an X error must not end us.
        self._on_error = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)(lambda d, e: 0)
        x.XSetErrorHandler(self._on_error)
        self.dpy = x.XOpenDisplay(None)
        if self.dpy:
            self.root = x.XDefaultRootWindow(self.dpy)

        class Attrs(ctypes.Structure):
            _fields_ = [("x", ctypes.c_int), ("y", ctypes.c_int), ("width", ctypes.c_int),
                        ("height", ctypes.c_int), ("border_width", ctypes.c_int), ("depth", ctypes.c_int),
                        ("visual", ctypes.c_void_p), ("root", ctypes.c_ulong), ("class_", ctypes.c_int),
                        ("bit_gravity", ctypes.c_int), ("win_gravity", ctypes.c_int),
                        ("backing_store", ctypes.c_int), ("backing_planes", ctypes.c_ulong),
                        ("backing_pixel", ctypes.c_ulong), ("save_under", ctypes.c_int),
                        ("colormap", ctypes.c_ulong), ("map_installed", ctypes.c_int),
                        ("map_state", ctypes.c_int), ("all_event_masks", ctypes.c_long),
                        ("your_event_mask", ctypes.c_long), ("do_not_propagate_mask", ctypes.c_long),
                        ("override_redirect", ctypes.c_int), ("screen", ctypes.c_void_p)]

        class Hint(ctypes.Structure):
            _fields_ = [("res_name", ctypes.c_void_p), ("res_class", ctypes.c_void_p)]

        class Configure(ctypes.Structure):
            _fields_ = [("type", ctypes.c_int), ("serial", ctypes.c_ulong), ("send_event", ctypes.c_int),
                        ("display", ctypes.c_void_p), ("event", ctypes.c_ulong), ("window", ctypes.c_ulong),
                        ("x", ctypes.c_int), ("y", ctypes.c_int), ("width", ctypes.c_int),
                        ("height", ctypes.c_int), ("border_width", ctypes.c_int), ("above", ctypes.c_ulong),
                        ("override_redirect", ctypes.c_int)]

        class Event(ctypes.Union):
            _fields_ = [("xconfigure", Configure), ("pad", ctypes.c_long * 24)]

        self.Attrs, self.Hint, self.Event = Attrs, Hint, Event

    def windows(self):
        """{xid: (x, y, width, height, border)} of the shown .exe windows."""
        if not self.dpy:
            return {}
        c, x = self.c, self.x
        root, parent, kids, n = c.c_ulong(), c.c_ulong(), c.POINTER(c.c_ulong)(), c.c_uint()
        if not x.XQueryTree(self.dpy, self.root, c.byref(root), c.byref(parent), c.byref(kids), c.byref(n)):
            return {}
        ids = [kids[i] for i in range(n.value)]
        if kids:
            x.XFree(kids)
        out = {}
        for w in ids:
            hint = self.Hint()
            if not x.XGetClassHint(self.dpy, w, c.byref(hint)):
                continue
            names = []
            for ptr in (hint.res_name, hint.res_class):
                if ptr:
                    names.append(c.string_at(ptr).decode("utf-8", "replace").lower())
                    x.XFree(ptr)
            if not any(nm.endswith(".exe") for nm in names):
                continue
            a = self.Attrs()
            if not x.XGetWindowAttributes(self.dpy, w, c.byref(a)) or a.override_redirect or a.map_state != 2:
                continue
            out[w] = (a.x, a.y, a.width, a.height, a.border_width)
        return out

    def prop32(self, xid, name):
        """A 32-bit list property (CARDINAL, ATOM...) as Python ints, or None."""
        c, x = self.c, self.x
        atom = x.XInternAtom(self.dpy, name.encode(), 1)
        if not atom:
            return None
        typ, fmt, n, after, data = c.c_ulong(), c.c_int(), c.c_ulong(), c.c_ulong(), c.c_void_p()
        if x.XGetWindowProperty(self.dpy, xid, atom, 0, 64, 0, 0, c.byref(typ), c.byref(fmt), c.byref(n),
                                c.byref(after), c.byref(data)) != 0 or not data.value:
            return None
        try:
            if fmt.value != 32:
                return None
            # Xlib hands 32-bit items back as longs.
            return list(c.cast(data, c.POINTER(c.c_ulong))[:n.value])
        finally:
            x.XFree(data)

    def atom_name(self, atom):
        ptr = self.x.XGetAtomName(self.dpy, atom)
        if not ptr:
            return str(atom)
        try:
            return self.c.string_at(ptr).decode("utf-8", "replace")
        finally:
            self.x.XFree(ptr)

    def name(self, xid):
        ptr = self.c.c_void_p()
        if not self.x.XFetchName(self.dpy, xid, self.c.byref(ptr)) or not ptr.value:
            return ""
        try:
            return self.c.string_at(ptr.value).decode("utf-8", "replace")
        finally:
            self.x.XFree(ptr)

    def describe(self):
        """For the diagnostics: each shown .exe window with its X place,
        title, frame extents and state."""
        out = []
        for xid, geo in sorted(self.windows().items()):
            ext = self.prop32(xid, "_NET_FRAME_EXTENTS")
            state = [self.atom_name(a).replace("_NET_WM_STATE_", "").lower()
                     for a in (self.prop32(xid, "_NET_WM_STATE") or [])]
            out.append({"xid": xid, "geo": geo, "title": self.name(xid), "extents": ext, "state": state})
        return out

    def notify(self, xid, geo):
        ev = self.Event()
        cf = ev.xconfigure
        cf.type, cf.send_event, cf.display, cf.event, cf.window = 22, 1, self.dpy, xid, xid
        cf.x, cf.y, cf.width, cf.height, cf.border_width = geo
        self.x.XSendEvent(self.dpy, xid, 0, 1 << 17, self.c.byref(ev))  # StructureNotifyMask
        self.x.XFlush(self.dpy)


def sync_windows(xs, last, sent, log=None):
    """One look: tell Wine about each window that stayed put since the last
    look, at most every other look. Returns the windows told."""
    told = []
    cur = xs.windows()
    for xid, geo in cur.items():
        if last.get(xid) == geo:
            if sent.get(xid) == geo:
                sent.pop(xid)        # told last time: skip one look
                continue
            xs.notify(xid, geo)
            sent[xid] = geo
            told.append(xid)
            if log and last.get(("logged", xid)) != geo:
                log("0x%x %dx%d+%d+%d" % (xid, geo[2], geo[3], geo[0], geo[1]))
                last[("logged", xid)] = geo
    for k in [k for k in last if not isinstance(k, tuple) and k not in cur]:
        last.pop(k, None)
        sent.pop(k, None)
    last.update(cur)
    return told


def watch_blank(cfg, exe):
    """Start the watcher for a program's windows, in the background: it hides
    the empty ones and keeps Wine told where they really are."""
    if not exe or not which("hyprctl") or not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        return None
    try:
        return subprocess.Popen([sys.executable, os.path.abspath(__file__), "watch-blank",
                                 json.dumps({"cellar": cfg["id"], "exe": exe})],
                                stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                                start_new_session=True)
    except OSError:
        return None


def cmd_watch_blank(a, sleep=time.sleep, now=time.monotonic, limit=12 * 3600):
    """While the program runs, hide its big untitled windows once they have
    stayed for a moment (a splash or a drag image comes and goes)."""
    cfg = load_cellar(a.get("cellar"))
    exe = (a.get("exe") or "").lower()
    start, seen, hidden, gone = now(), {}, [], 0
    hide = not (cfg.get("options") or {}).get("showBlank")
    xs = xsync() if not (cfg.get("options") or {}).get("noWindowSync") else None
    last, sent, log = {}, {}, sync_logger(cfg)
    links_at = now()
    ran = quit_ = False
    trail_at = now()
    events = hypr_events() if hide else None
    fresh = set()
    while now() - start < limit:
        # A program may register its link scheme only when it starts a
        # browser sign-in, and Wine writes that to its file every 30 s.
        if now() - links_at >= 15:
            links_at = now()
            try:
                sync_url_handlers(load_cellar(cfg["id"]))
                scrub_url_logs(cfg)
            except Exception:  # noqa: BLE001 - a link entry must not stop the watcher
                pass
        pids = {p["pid"] for p in wine_processes(cfg, apps_only=True) if p["name"].lower() == exe}
        if not pids:
            gone += 1
            # The program takes a while to show up, and may have quit.
            # Once it ran, a gap is FL Studio starting itself again (after
            # an unlock), so give it half a minute.
            if gone > (20 if ran else 40 if now() - start < 90 else 3):
                quit_ = ran
                break
        else:
            ran = True
            gone = 0
            t = now()
            if xs:
                try:
                    sync_windows(xs, last, sent, log)
                except Exception:  # noqa: BLE001 - X going away must not stop the watcher
                    xs = None
            clients = hypr_clients()
            owners = shown_pids(clients, pids, exe)
            if owners:
                try:
                    mark_shown(cfg, owners)
                except OSError:
                    pass
            for c in titled_hidden(clients, exe):
                show_window(c["address"])
            if is_fl(exe) and now() - trail_at >= 60:
                trail_at = now()
                try:
                    license_watch(cfg)
                except Exception:  # noqa: BLE001 - a note for the report only
                    pass
            for c in (blank_windows(clients, pids, exe) if hide else []):
                addr = c["address"]
                # One that opened untitled (the event socket saw it map)
                # goes at once; one that only lost its title waits a moment.
                first = seen.setdefault(addr, t - BLANK_AFTER if addr in fresh else t)
                if t - first >= BLANK_AFTER and hide_window(addr):
                    hidden.append(addr)
                    seen.pop(addr, None)
        if events and events.alive():
            new = events.wait(1.5, exe)
            fresh |= new
            if new:
                # Wine sets a window's size just after it maps.
                sleep(0.05)
        else:
            sleep(1.5)
    if events:
        events.close()
    if quit_ and is_fl(exe):
        try:
            settle_after_quit(cfg, sleep)
            license_log(cfg, "kapanış")
        except Exception:  # noqa: BLE001 - a note for the report only
            pass
    return {"hidden": hidden}


def is_fl(exe):
    return bool(re.match(r"^fl(64)?\.exe$", (exe or "").lower()))


def settle_after_quit(cfg, sleep=time.sleep):
    """Let Wine write what the program left in the registry: wineserver
    saves when the last program quits, and every 30 s while others run."""
    if wine_processes(cfg, apps_only=True):
        sleep(35)
    else:
        wineserver_wait(cfg, timeout=40)

def xsync():
    try:
        xs = XSync()
    except Exception:  # noqa: BLE001 - no X library or display: nothing to sync
        return None
    return xs if xs.dpy else None


def sync_logger(cfg):
    """Each window place told to Wine, for the diagnostics and bug reports."""
    path = os.path.join(LOGS, "pencere-%s.log" % cfg.get("id", "x"))

    def log(line):
        try:
            os.makedirs(LOGS, exist_ok=True)
            with open(path, "a", encoding="utf-8") as f:
                f.write("%s %s\n" % (time.strftime("%H:%M:%S"), line))
        except OSError:
            pass
    try:
        if os.path.getsize(path) > 200000:
            os.remove(path)
    except OSError:
        pass
    return log

# ============================================================== diagnose

def _out(cmd, timeout=5):
    """A command's output, or "" when it is missing or fails."""
    if not which(cmd[0]):
        return ""
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout).stdout or ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


def _short(text, n=80):
    text = str(text if text is not None else "").replace("\n", " ")
    return text if len(text) <= n else text[:n - 1] + "…"


def _home(text):
    return str(text).replace(HOME, "~") if HOME and HOME != "/" else str(text)


def diagnose_text(cfg):
    """One plain report on a cellar's windows, screens, sound and last log,
    for pasting into a message."""
    lines = ["# SxMcellar tanı — %s" % time.strftime("%Y-%m-%d %H:%M:%S"), ""]
    s = read_settings(cfg)
    try:
        r = find_runner(cfg.get("runner"))
        runner = r.get("version") or r.get("label") or r["id"]
    except Fail:
        runner = "yok"
    lines += ["## Kiler", "ad: %s" % cfg.get("name"), "wine: %s" % runner,
              "windows: %s  ses: %s  dpi: %s  pencere: %s" % (s["winver"], s["audio"] or "otomatik",
                                                             s["dpi"], s.get("graphics", "x11")),
              "seçenekler: %s" % json.dumps(cfg.get("options", {}), sort_keys=True),
              "ortam değişkenleri: %s" % (", ".join(sorted(cfg.get("env", {}))) or "-")]
    user = load_hive(os.path.join(cfg["prefix"], "user.reg"))
    x11 = user.get("Software\\Wine\\X11 Driver")
    if x11:
        lines.append("X11 Driver: " + ", ".join("%s=%s" % (n, d) for n, _t, d in x11[1].values()))
    lines += image_line_keys(cfg)
    lines += url_lines(cfg)
    shim = os.path.join(CACHE_DIR, "noshape.so")
    netshim = os.path.join(CACHE_DIR, "netshim.so")
    lines.append("ağ bağdaştırıcıları (Wine'ın gördüğü): %s; ek %s%s" % (
        ", ".join(wine_adapters()) if not (cfg.get("options") or {}).get("keepAdapters") else "hepsi",
        "kapalı" if (cfg.get("options") or {}).get("keepAdapters") else "hazır" if os.path.isfile(netshim)
        else "henüz derlenmedi", ", Wine arka planı eksiz başlamış (sonraki açılışta yenilenir)"
        if prefix_lacks_shim(cfg, netshim if os.path.isfile(netshim) else None) else ""))
    lines.append("C: seri numarası: %s" % ("sabit" if os.path.exists(os.path.join(
        cfg["prefix"], "drive_c", ".windows-serial")) else "Wine'ın verdiği"))
    lines.append("siyah kutu düzeltmesi: %s" % (
        "kapalı" if (cfg.get("options") or {}).get("keepShapes")
        else "hazır" if os.path.isfile(shim) else "henüz derlenmedi (C derleyicisi gerekir)"))
    drive = os.path.join(cfg["prefix"], "drive_c")
    wv = [os.path.join(drive, pf, "Microsoft", "EdgeWebView", "Application") for pf in ("Program Files (x86)",
                                                                                           "Program Files")]
    wv = [v for d in wv if os.path.isdir(d) for v in sorted(os.listdir(d)) if re.match(r"^\d+\.", v)]
    if wv:
        lines.append("webview2: %s, windows %s, argümanlar %s" % (
            wv[-1], user.value("Software\\Wine\\AppDefaults\\msedgewebview2.exe", "Version") or "kiler",
            (cfg.get("env") or {}).get("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS",
                                       os.environ.get("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS", WEBVIEW2_ARGS))))
    over = s.get("overrides") or {}
    if over:
        lines.append("dll: " + _short(", ".join("%s=%s" % kv for kv in sorted(over.items())), 300))
    lines.append("")

    lines.append("## Oturum")
    for k in ("XDG_SESSION_TYPE", "WAYLAND_DISPLAY", "DISPLAY", "GDK_SCALE", "QT_SCALE_FACTOR"):
        lines.append("%s=%s" % (k, os.environ.get(k, "")))
    hypr_ver = _out(["hyprctl", "version"]).split("\n")[0]
    if hypr_ver:
        lines.append(_short(hypr_ver, 120))
    for opt in ("xwayland:force_zero_scaling", "xwayland:use_nearest_neighbor"):
        out = _out(["hyprctl", "-j", "getoption", opt])
        try:
            d = json.loads(out)
            val = next((d[k] for k in ("int", "bool", "float", "str", "value", "data") if d.get(k) is not None),
                       None) if isinstance(d, dict) else None
            lines.append("%s = %s" % (opt, val if val is not None else _short(out.strip(), 120)))
        except ValueError:
            if out.strip():
                lines.append("%s = %s" % (opt, _short(out.strip(), 120)))
    lines.append("")

    try:
        mons = json.loads(_out(["hyprctl", "-j", "monitors"]) or "[]")
    except ValueError:
        mons = []
    if mons:
        lines.append("## Ekranlar")
        for m in mons:
            if isinstance(m, dict):
                lines.append("%s %sx%s@%s konum %s,%s ölçek %s döndürme %s" % (
                    m.get("name"), m.get("width"), m.get("height"), round(float(m.get("refreshRate") or 0)),
                    m.get("x"), m.get("y"), m.get("scale"), m.get("transform")))
        lines.append("")

    procs = wine_processes(cfg)
    pids = {p["pid"] for p in procs}
    try:
        clients = json.loads(_out(["hyprctl", "-j", "clients"]) or "[]")
    except ValueError:
        clients = []
    wins = [c for c in clients if isinstance(c, dict) and (c.get("pid") in pids or
            str(c.get("class") or "").lower().endswith(".exe"))]
    lines.append("## Wine pencereleri (%d)" % len(wins))
    for c in wins:
        flags = [f for f in ("floating", "xwayland", "pinned") if c.get(f)]
        if c.get("fullscreen"):
            flags.append("fullscreen")
        lines.append("- %s | %s | konum %s boyut %s | ekran %s | %s" % (
            _short(c.get("class"), 30), _short(c.get("title"), 50), c.get("at"), c.get("size"),
            c.get("monitor"), " ".join(flags) or "-"))
    lines.append("")

    lines += x_windows()
    try:
        with open(os.path.join(LOGS, "pencere-%s.log" % cfg["id"]), encoding="utf-8", errors="replace") as f:
            told = f.read().splitlines()[-10:]
    except OSError:
        told = []
    lines += ["## Wine'a bildirilen pencere yerleri (son %d)" % len(told)] + ["- " + l for l in told] + [""]
    lines += license_lines(cfg)
    others = [c for c in clients if isinstance(c, dict) and c.get("xwayland") and c not in wins]
    if others:
        lines.append("## Diğer XWayland pencereleri (%d)" % len(others))
        for c in others[:15]:
            lines.append("- %s | %s | pid %s" % (_short(c.get("class"), 30), _short(c.get("title"), 50), c.get("pid")))
        lines.append("")

    lines.append("## Wine süreçleri (%d)" % len(procs))
    for p in mark_windows(procs, window_pids()):
        lines.append("- %s pid %s%s" % (p["name"], p["pid"], "" if p.get("window") is None else
                                       (" pencereli" if p["window"] else " penceresiz")))
    if not procs:
        elsewhere = [p for p in scan_wine_procs() if not p.get("system")]
        lines.append("bu kilerde çalışan yok; başka yerde: %s" % (", ".join(
            "%s (%s)" % (p["name"], _home(p["prefix"])) for p in elsewhere[:8]) or "yok"))
    lines.append("")

    lines.append("## Ses")
    info = _out(["pactl", "info"])
    for ln in info.splitlines():
        if ln.split(":")[0].strip() in ("Server Name", "Default Sink", "Default Source", "Default Sample Specification"):
            lines.append(ln.strip())
    if not info:
        lines.append("pactl yok ya da ses sunucusu yanıt vermiyor")
    lines.append("pipewire-pulse: %s" % ("çalışıyor" if _out(["pgrep", "-x", "pipewire-pulse"]).strip() else "çalışmıyor"))
    lines.append("wineasio: %s" % (_home(find_wineasio()) or "yok"))
    lines.append("")

    log = ""
    try:
        names = [n for n in os.listdir(LOGS) if n.startswith(cfg["id"] + "-") and n.endswith(".log")]
        log = max((os.path.join(LOGS, n) for n in names), key=os.path.getmtime) if names else ""
    except OSError:
        pass
    lines.append("## Son kayıt %s" % (_home(os.path.basename(log)) if log else "yok"))
    if log:
        try:
            with open(log, encoding="utf-8", errors="replace") as f:
                tail = f.read().splitlines()
        except OSError:
            tail = []
        keep = [ln for ln in tail if re.search(r"err:|warn:|error|fail|unable|cannot|not found|exception",
                                                ln, re.I)]
        for ln in (keep[-40:] or tail[-25:]):
            lines.append(_short(_home(ln), 200))
    try:
        schemes = list(url_protocols(cfg))
    except OSError:
        schemes = []
    return hide_secrets("\n".join(lines) + "\n", schemes)


def x_windows(limit=20, xs=None):
    """The same windows as X (XWayland) sees them: place and size there,
    frame extents and state, next to Hyprland's."""
    xs = xs or xsync()
    if not xs:
        return ["## X pencereleri: X'e bağlanılamadı (DISPLAY %s)" % (os.environ.get("DISPLAY") or "yok"), ""]
    rows = xs.describe()
    out = ["## X pencereleri (%d)" % len(rows)]
    for r in rows[:limit]:
        x, y, w, h, _b = r["geo"]
        out.append("- 0x%x %s | X %dx%d+%d+%d | çerçeve %s | %s" % (
            r["xid"], _short(r["title"], 40) or "(adsız)", w, h, x, y,
            ",".join(str(v) for v in r["extents"]) if r["extents"] else "yok",
            " ".join(r["state"]) or "-"))
    if not rows:
        out.append("- yok")
    return out + [""]


def image_line_keys(cfg, limit=25):
    """Where FL Studio keeps its registration, by key name and value count
    only: what a .reg or a sign-in wrote, never what it holds."""
    out = []
    for hive, root in (("user.reg", "HKCU"), ("system.reg", "HKLM")):
        h = load_hive(os.path.join(cfg["prefix"], hive))
        keys = sorted((path, len(vals)) for path, vals in h.keys.values() if "image-line" in path.lower())
        for path, n in keys[:limit]:
            out.append("  %s\\%s (%d değer)" % (root, path, n))
        if len(keys) > limit:
            out.append("  %s: %d anahtar daha" % (root, len(keys) - limit))
    return ["Image-Line anahtarları (yalnızca adlar):"] + (out or ["  yok"])


def _digest(items):
    return hashlib.sha256(repr(sorted(items)).encode("utf-8", "replace")).hexdigest()[:8]


def license_state(cfg, net="/sys/class/net"):
    """What FL Studio's unlock rests on, without what it holds: how many
    registration values there are and a short fingerprint of them, how many
    Image-Line settings there are, and what Wine shows the program of the
    machine (network adapters, drive letters, machine id), so a report can
    tell a lost unlock from one the program threw away because the machine
    looked different."""
    st = {}
    regs, settings = [], 0
    for hive, root in (("user.reg", "HKCU"), ("system.reg", "HKLM")):
        try:
            h = load_hive(os.path.join(cfg["prefix"], hive))
        except OSError:
            continue
        for low, (path, vals) in h.keys.items():
            if "image-line" not in low:
                continue
            if "\\registrations" in low:
                regs += [(root, low, n, repr(v)) for n, v in vals.items()]
            elif root == "HKCU":
                settings += len(vals)
        if root == "HKLM":
            guid = h.value("Software\\Microsoft\\Cryptography", "MachineGuid")
            st["machine"] = _digest([str(guid)]) if guid else "yok"
    st["reg"] = len(regs)
    st["regHash"] = _digest(regs) if regs else "-"
    st["settings"] = settings
    adapters, shim = [], not (cfg.get("options") or {}).get("keepAdapters")
    try:
        for n in sorted(os.listdir(net)):
            # What Wine shows the program: without the virtual ones while
            # the adapter shim is on.
            if n == "lo" or (shim and n.startswith(VIRTUAL_IFACES)):
                continue
            try:
                with open(os.path.join(net, n, "address")) as f:
                    addr = f.read().strip()
            except OSError:
                addr = ""
            adapters.append((n, addr))
    except OSError:
        pass
    st["net"] = ",".join(n for n, _ in adapters) or "yok"
    st["netHash"] = _digest(adapters) if adapters else "-"
    try:
        st["drives"] = ",".join(sorted(d for d in os.listdir(os.path.join(cfg["prefix"], "dosdevices"))
                                       if re.match(r"^[a-z]:$", d)))
    except OSError:
        st["drives"] = "yok"
    st["host"] = _digest([socket.gethostname()])
    names = license_files(cfg)
    st["files"] = len(names)
    st["filesHash"] = _digest(names) if names else "-"
    return st


def license_files(cfg, limit=3000):
    """Image-Line's files in the cellar's user and program data, by name and
    size only: a sign-in that keeps the account's unlock in a file (not the
    registry) shows up here."""
    drive = os.path.join(cfg["prefix"], "drive_c")
    roots = [os.path.join(drive, "ProgramData", "Image-Line")]
    try:
        users = [u for u in os.listdir(os.path.join(drive, "users")) if u.lower() != "public"]
    except OSError:
        users = []
    for u in users:
        for sub in (("AppData", "Roaming"), ("AppData", "Local"), ("Application Data",), ("Local Settings",)):
            roots.append(os.path.join(drive, "users", u, *sub, "Image-Line"))
    out = []
    for root in roots:
        if os.path.islink(root) or not os.path.isdir(root):
            continue
        for d, dirs, files in os.walk(root):
            # Caches and logs change all the time and say nothing.
            dirs[:] = [x for x in dirs if x.lower() not in ("cache", "caches", "logs", "temp", "tmp", "ebwebview")]
            for f in files:
                path = os.path.join(d, f)
                try:
                    size = os.path.getsize(path)
                except OSError:
                    continue
                out.append((os.path.relpath(path, drive).lower(), size))
                if len(out) >= limit:
                    return out
    return out


LICENSE_FIELDS = (("reg", "kayıt"), ("regHash", "kayıt izi"), ("settings", "ayar"), ("net", "ağ"),
                  ("netHash", "ağ izi"), ("drives", "sürücüler"), ("machine", "makine"), ("host", "ad"),
                  ("files", "dosya"), ("filesHash", "dosya izi"))


def license_log(cfg, when, state=None):
    """One line in logs/lisans-<id>.log, saying what changed since the last."""
    st = state or license_state(cfg)
    path = os.path.join(CACHE_DIR, "lisans", cfg["id"] + ".json")
    last = read_json(path, {}) or {}
    changed = [label for key, label in LICENSE_FIELDS if last and str(last.get(key)) != str(st.get(key))]
    changed = [c for c in changed if not (c.startswith("dosya") and last.get("files") is None)]
    line = "%s %s | kayıt %s değer #%s | ayar %s değer | dosya %s #%s | ağ %s #%s | sürücüler %s | makine #%s | ad #%s%s" % (
        time.strftime("%m-%d %H:%M:%S"), when, st["reg"], st["regHash"], st["settings"], st.get("files", "-"),
        st.get("filesHash", "-"), st["net"], st["netHash"], st["drives"], st.get("machine", "-"), st["host"],
        " | değişti: " + ", ".join(changed) if changed else "")
    try:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        write_json(path, st)
        os.makedirs(LOGS, exist_ok=True)
        with open(os.path.join(LOGS, "lisans-%s.log" % cfg["id"]), "a", encoding="utf-8") as f:
            f.write(line + "\n")
    except OSError:
        pass
    return line


def license_watch(cfg):
    """While FL Studio runs: a line only when its registration or what Wine
    shows of the machine changed (a sign-in that wrote, or threw away)."""
    st = license_state(cfg)
    last = read_json(os.path.join(CACHE_DIR, "lisans", cfg["id"] + ".json"), {}) or {}
    if last and all(str(last.get(k)) == str(st.get(k)) for k in ("reg", "regHash", "netHash", "drives")):
        return None
    return license_log(cfg, "çalışırken", st)


def license_lines(cfg, n=12):
    try:
        with open(os.path.join(LOGS, "lisans-%s.log" % cfg["id"]), encoding="utf-8", errors="replace") as f:
            rows = f.read().splitlines()[-n:]
    except OSError:
        rows = []
    return ["## Lisans ve ayar izi, açılış ve kapanışta (son %d; değerler yazılmaz)" % len(rows)] + \
        ["- " + r for r in rows] + [""]


def url_lines(cfg):
    """The link schemes the cellar has and whether the browser hands them over."""
    try:
        schemes = url_protocols(cfg)
    except OSError:
        schemes = {}
    out = []
    for sc in sorted(schemes):
        here = os.path.isfile(url_handler_path(cfg["id"], sc))
        default = _out(["xdg-mime", "query", "default", "x-scheme-handler/" + sc]).strip()
        out.append("  %s: %s%s" % (sc, "bağlı" if here else "bağlı değil",
                                   ", varsayılan " + default if default else ""))
        out.append("    açan komut: %s%s" % (_short(_home(schemes[sc]), 160),
                                             ", DDE ile" if url_dde(cfg, sc) else ""))
    return ["Bağlantı şemaları (tarayıcıdan dönüş):"] + (out or ["  yok"])


def cmd_diagnose(a):
    cfg = load_cellar(a.get("cellar"))
    scrub_url_logs(cfg)
    text = diagnose_text(cfg)
    os.makedirs(CACHE_DIR, exist_ok=True)
    path = os.path.join(CACHE_DIR, "tani-%s.txt" % cfg["id"])
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    return {"path": path, "text": text}


COMMANDS = {
    "list": cmd_list, "runners": cmd_runners, "info": cmd_info, "size": cmd_size,
    "create": cmd_create, "delete": cmd_delete, "rename": cmd_rename, "clone": cmd_clone, "adopt": cmd_adopt,
    "programs": cmd_programs, "add-program": cmd_add_program, "set-program": cmd_set_program,
    "launcher": cmd_launcher, "run": cmd_run, "tool": cmd_tool, "install": cmd_install,
    "ps": cmd_ps, "kill": cmd_kill, "log": cmd_log, "settings": cmd_settings, "set": cmd_set,
    "components": cmd_components, "component": cmd_component,
    "reg-children": cmd_reg_children, "reg-search": cmd_reg_search, "reg-set": cmd_reg_set,
    "reg-delete": cmd_reg_delete, "reg-add-key": cmd_reg_add_key, "reg-preview": cmd_reg_preview,
    "reg-import": cmd_reg_import, "reg-export": cmd_reg_export, "program-keys": cmd_program_keys,
    "snapshots": cmd_snapshots, "snapshot": cmd_snapshot, "snapshot-diff": cmd_snapshot_diff,
    "snapshot-restore": cmd_snapshot_restore, "snapshot-delete": cmd_snapshot_delete,
    "backup": cmd_backup, "backup-restore": cmd_backup_restore,
    "mounts": cmd_mounts, "mount": cmd_mount, "unmount": cmd_unmount,
    "runner-releases": cmd_runner_releases, "runner-install": cmd_runner_install,
    "runner-remove": cmd_runner_remove, "diagnose": cmd_diagnose,
    "watch-blank": cmd_watch_blank, "open-url": cmd_open_url,
}


def call(name, args):
    fn = COMMANDS.get(name)
    if not fn:
        raise Fail("Unknown command", name)
    res = fn(args or {})
    res["ok"] = True
    return res


def main(argv):
    if not argv or argv[0] in ("-h", "--help", "help"):
        print(__doc__.strip())
        return 0
    name = argv[0]
    rest = argv[1:]
    if name == "run" and rest and not rest[0].startswith("{"):
        # sxm-cellar run CELLAR PROGRAM-OR-FILE [ARGS...]
        args = {"cellar": rest[0], "target": rest[1] if len(rest) > 1 else "", "args": rest[2:]}
    elif name == "open-url" and rest and not rest[0].startswith("{"):
        # sxm-cellar open-url CELLAR URL (the browser, through a launcher entry)
        args = {"cellar": rest[0], "url": rest[1] if len(rest) > 1 else ""}
    elif rest:
        try:
            args = json.loads(rest[0])
        except ValueError:
            emit({"error": "Arguments are one JSON object"})
            return 1
    else:
        args = {}

    # Stop (the shell's Stop button sends SIGTERM): one "Stopped" line.
    def stopped(*_):
        raise KeyboardInterrupt
    signal.signal(signal.SIGTERM, stopped)
    try:
        emit(call(name, args))
        return 0
    except Fail as e:
        emit(dict(e.extra, error=e.message, detail=e.detail))
        return 1
    except KeyboardInterrupt:
        emit({"error": "Stopped"})
        return 1
    except ValueError as e:
        if "null byte" not in str(e):
            emit({"error": "Something went wrong", "detail": "%s: %s%s" % (type(e).__name__, e, where(e))})
            return 1
        # A NUL got past no_nul() into a path or an argument.
        emit({"error": "A path or setting of this program holds a hidden character",
              "detail": "%s%s" % (e, where(e))})
        return 1
    except Exception as e:  # noqa: BLE001 - one line for the shell, never a traceback
        emit({"error": "Something went wrong", "detail": "%s: %s%s" % (type(e).__name__, e, where(e))})
        return 1


def where(e):
    """' (line N, in function)' of the deepest frame in this file, so a
    report from someone's machine says where it broke."""
    import traceback
    here = os.path.abspath(__file__)
    last = None
    for f in traceback.extract_tb(e.__traceback__):
        if os.path.abspath(f.filename) == here:
            last = f
    return " (line %d, in %s)" % (last.lineno, last.name) if last else ""


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
