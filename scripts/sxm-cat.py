#!/usr/bin/env python3
"""The SxM cat in the terminal (kitty or any truecolor terminal).

    sxm-cat              idle: blinks, twitches an ear, glances around
    sxm-cat --spin       the logo turns in 3D, shaded with ASCII
    sxm-cat --once       one still frame
    sxm-cat --greet      new terminal: the 3D cat turns once, with system info
    sxm-cat --greet --live   ...and keeps turning until the first command

The shape comes from components/mascot/CatPaths.js, the same paths the shell
draws, and the colours from the shell's palette (~/.cache/sxmshell/palette.json,
written by the shell whenever the theme changes). No dependencies.
"""

import argparse
import json
import math
import os
import re
import select
import shlex
import shutil
import signal
import socket
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.realpath(__file__))
CAT_JS = os.path.join(os.path.dirname(HERE), "components", "mascot", "CatPaths.js")

EMPTY, BODY, EYE, PUPIL, NOSE = 0, 1, 2, 3, 4
RAMP = ".:-=+*#%@"
VIEW_W, VIEW_H = 100.0, 120.0
DEPTH = 14.0

# Used only when the shell has not written its palette yet.
DEFAULT_PALETTE = {"fg": "#e8e6e3", "dim": "#6b6966", "accent": "#e5484d", "bg": "#141414"}
HEX = re.compile(r"^#[0-9a-fA-F]{6}$")


# ---------------------------------------------------------------- geometry

def _read_js():
    with open(CAT_JS, encoding="utf-8") as f:
        return f.read()


def load_parts(js=None):
    js = js if js is not None else _read_js()
    block = js[js.index("var parts"):]
    block = block[: block.index("};")]
    return dict(re.findall(r'(\w+):\s*"([^"]+)"', block))


def _numbers(js, name, keys):
    m = re.search(r"var\s+" + name + r"\s*=\s*\{([^}]*)\}", js)
    vals = dict((k, float(v)) for k, v in re.findall(r"(\w+):\s*(-?[\d.]+)", m.group(1)))
    return tuple(vals[k] for k in keys)


_JS = _read_js()
PARTS = load_parts(_JS)
PIVOTS = {"earL": _numbers(_JS, "earPivotL", ["x", "y"]), "earR": _numbers(_JS, "earPivotR", ["x", "y"])}
PUPILS = {"eyeL": _numbers(_JS, "pupilL", ["cx", "cy", "rx", "ry"]), "eyeR": _numbers(_JS, "pupilR", ["cx", "cy", "rx", "ry"])}


def flatten(d, steps=10):
    """Absolute M/L/C/Q/Z path data to polygons (lists of (x, y))."""
    tokens = re.findall(r"[MLCQZ]|-?\d+(?:\.\d+)?", d)
    polys, cur, i, cmd = [], None, 0, None
    pos = (0.0, 0.0)

    def nums(n):
        nonlocal i
        out = [float(t) for t in tokens[i:i + n]]
        i += n
        return out

    while i < len(tokens):
        t = tokens[i]
        if t in "MLCQZ":
            cmd = t
            i += 1
            if cmd == "Z":
                if cur:
                    polys.append(cur)
                cur = None
                continue
        if cmd == "M":
            x, y = nums(2)
            cur = [(x, y)]
            pos = (x, y)
            cmd = "L"
        elif cmd == "L":
            x, y = nums(2)
            cur.append((x, y))
            pos = (x, y)
        elif cmd == "C":
            x1, y1, x2, y2, x, y = nums(6)
            x0, y0 = pos
            for k in range(1, steps + 1):
                u = k / steps
                a, b, c, e = (1 - u) ** 3, 3 * (1 - u) ** 2 * u, 3 * (1 - u) * u * u, u ** 3
                cur.append((a * x0 + b * x1 + c * x2 + e * x, a * y0 + b * y1 + c * y2 + e * y))
            pos = (x, y)
        elif cmd == "Q":
            x1, y1, x, y = nums(4)
            x0, y0 = pos
            for k in range(1, steps + 1):
                u = k / steps
                a, b, c = (1 - u) ** 2, 2 * (1 - u) * u, u * u
                cur.append((a * x0 + b * x1 + c * x, a * y0 + b * y1 + c * y))
            pos = (x, y)
        else:
            i += 1
    if cur:
        polys.append(cur)
    return polys


def inside(poly, x, y):
    """Even-odd point in polygon."""
    hit = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def rotate(points, pivot, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    px, py = pivot
    return [(px + (x - px) * c - (y - py) * s, py + (x - px) * s + (y - py) * c) for x, y in points]


def _bbox(poly):
    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    return min(xs), min(ys), max(xs), max(ys)


_POLYS = {name: flatten(d)[0] for name, d in PARTS.items()}


# ---------------------------------------------------------------- the face

class Pose:
    """blink 0 (open) .. 1 (shut); earL/earR in degrees; look -1 .. 1."""

    def __init__(self, blink=0.0, earL=0.0, earR=0.0, look=0.0):
        self.blink, self.earL, self.earR, self.look = blink, earL, earR, look

    def __repr__(self):
        return "Pose(blink=%.2f, earL=%.1f, earR=%.1f, look=%.2f)" % (self.blink, self.earL, self.earR, self.look)


def raster(pose, w, h, holes=False):
    """The cat as a w x h grid of EMPTY/BODY/EYE/PUPIL/NOSE.

    holes=True leaves eyes and pupils EMPTY (the 3D logo is cut through)."""
    body = [_POLYS["head"], _POLYS["dripMain"], _POLYS["dripSide"], _POLYS["dripDot"],
            rotate(_POLYS["earL"], PIVOTS["earL"], pose.earL),
            rotate(_POLYS["earR"], PIVOTS["earR"], pose.earR)]
    boxes = [_bbox(p) for p in body]
    eyes = []
    for name in ("eyeL", "eyeR"):
        poly = _POLYS[name]
        x0, y0, x1, y1 = _bbox(poly)
        lid = y0 + max(0.0, min(1.0, pose.blink)) * (y1 - y0)
        cx, cy, rx, ry = PUPILS[name]
        eyes.append((poly, (x0, y0, x1, y1), lid, (cx + 4.0 * pose.look, cy, rx, ry)))
    nose = _POLYS["nose"]
    nb = _bbox(nose)

    sx, sy = VIEW_W / w, VIEW_H / h
    grid = []
    for j in range(h):
        y = (j + 0.5) * sy
        row = []
        for i in range(w):
            x = (i + 0.5) * sx
            v = EMPTY
            for poly, (x0, y0, x1, y1) in zip(body, boxes):
                if x0 <= x <= x1 and y0 <= y <= y1 and inside(poly, x, y):
                    v = BODY
                    break
            if v == BODY:
                for poly, (x0, y0, x1, y1), lid, (cx, cy, rx, ry) in eyes:
                    if x0 <= x <= x1 and y0 <= y <= y1 and inside(poly, x, y):
                        if y < lid:
                            v = BODY
                        elif ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                            v = EMPTY if holes else PUPIL
                        else:
                            v = EMPTY if holes else EYE
                        break
                if v == BODY and nb[0] <= x <= nb[2] and nb[1] <= y <= nb[3] and inside(nose, x, y):
                    v = NOSE
            row.append(v)
        grid.append(row)
    return grid


# ---------------------------------------------------------------- output

def _rgb(hex_):
    return int(hex_[1:3], 16), int(hex_[3:5], 16), int(hex_[5:7], 16)


def _fg(rgb):
    return "\x1b[38;2;%d;%d;%dm" % rgb


def _bg(rgb):
    return "\x1b[48;2;%d;%d;%dm" % rgb


RESET = "\x1b[0m"


def render(pose, cols, rows, palette, color=True):
    """Half-block picture: each cell is two square pixels."""
    s = min(cols / VIEW_W, rows * 2 / VIEW_H)
    cw, ch = max(1, int(VIEW_W * s)), max(1, int(VIEW_H * s))
    cat = raster(pose, cw, ch)
    ox, oy = (cols - cw) // 2, (rows * 2 - ch) // 2
    fill = {BODY: _rgb(palette["fg"]), PUPIL: _rgb(palette["fg"]), NOSE: _rgb(palette["accent"])}

    def px(i, j):
        i, j = i - ox, j - oy
        if 0 <= i < cw and 0 <= j < ch:
            return fill.get(cat[j][i])
        return None

    lines = []
    for r in range(rows):
        out, last = [], None
        for c in range(cols):
            a, b = px(c, 2 * r), px(c, 2 * r + 1)
            if a is None and b is None:
                ch_, code = " ", RESET
            elif a == b:
                ch_, code = "█", _fg(a)
            elif b is None:
                ch_, code = "▀", RESET + _fg(a)
            elif a is None:
                ch_, code = "▄", RESET + _fg(b)
            else:
                ch_, code = "▀", _fg(a) + _bg(b)
            if color and code != last:
                out.append(code)
                last = code
            out.append(ch_)
        if color:
            out.append(RESET)
        lines.append("".join(out))
    return lines


_SOLIDS = {}


def _solid(res_w, res_h):
    """Surface samples of the extruded logo: (x, y, z, nx, ny, nz, nose)."""
    key = (res_w, res_h)
    if key in _SOLIDS:
        return _SOLIDS[key]
    g = raster(Pose(), res_w, res_h, holes=True)
    sx, sy = VIEW_W / res_w, VIEW_H / res_h
    step = max(sx, 0.5)
    pts = []
    half = DEPTH / 2
    for j in range(res_h):
        for i in range(res_w):
            v = g[j][i]
            if v == EMPTY:
                continue
            x, y = (i + 0.5) * sx - VIEW_W / 2, (j + 0.5) * sy - VIEW_H / 2
            nose = v == NOSE
            pts.append((x, y, half, 0.0, 0.0, 1.0, nose))
            pts.append((x, y, -half, 0.0, 0.0, -1.0, False))
            nx = ny = 0.0
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ii, jj = i + di, j + dj
                if not (0 <= ii < res_w and 0 <= jj < res_h) or g[jj][ii] == EMPTY:
                    nx += di
                    ny += dj
            if nx or ny:
                n = math.hypot(nx, ny)
                z = -half
                while z <= half:
                    pts.append((x, y, z, nx / n, ny / n, 0.0, False))
                    z += step
    _SOLIDS[key] = pts
    return pts


LIGHT = (lambda v: tuple(c / math.sqrt(sum(k * k for k in v)) for c in v))((-0.5, -0.6, 1.0))


def spin_frame(deg, cols, rows, palette, color=True):
    """The logo extruded and turned deg degrees about its vertical axis."""
    s = min(cols / 110.0, rows * 2 / 125.0)
    res_w = max(8, int(VIEW_W * s * 1.6))
    res_h = max(8, int(VIEW_H * s * 1.6))
    a = math.radians(deg)
    c, sn = math.cos(a), math.sin(a)
    lx, ly, lz = LIGHT
    zbuf = [[-1e9] * cols for _ in range(rows)]
    lum = [[None] * cols for _ in range(rows)]
    nose = [[False] * cols for _ in range(rows)]
    for x, y, z, nx, ny, nz, isnose in _solid(res_w, res_h):
        xr = x * c + z * sn
        zr = -x * sn + z * c
        col = int(cols / 2 + xr * s)
        row = int(rows / 2 + y * s / 2)
        if 0 <= col < cols and 0 <= row < rows and zr > zbuf[row][col]:
            nxr = nx * c + nz * sn
            nzr = -nx * sn + nz * c
            if nzr < -0.05 and nz != 0:
                continue
            zbuf[row][col] = zr
            lum[row][col] = max(0.0, nxr * lx + ny * ly + nzr * lz)
            nose[row][col] = isnose
    fg, dim, acc = _rgb(palette["fg"]), _rgb(palette["dim"]), _rgb(palette["accent"])
    lines = []
    for r in range(rows):
        out, last = [], None
        for col in range(cols):
            v = lum[r][col]
            if v is None:
                ch_, code = " ", RESET
            else:
                k = min(len(RAMP) - 1, int(v * len(RAMP)))
                ch_ = RAMP[k]
                if nose[r][col]:
                    rgb = acc
                else:
                    t = 0.25 + 0.75 * v
                    rgb = tuple(int(d + (f - d) * t) for d, f in zip(dim, fg))
                code = _fg(rgb)
            if color and code != last:
                out.append(code)
                last = code
            out.append(ch_)
        if color:
            out.append(RESET)
        lines.append("".join(out))
    return lines


# ---------------------------------------------------------------- greeting

def _read(root, path):
    try:
        with open(os.path.join(root, path), encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def _uptime(seconds):
    m = int(seconds) // 60
    d, h, m = m // 1440, m // 60 % 24, m % 60
    parts = (["%dd" % d] if d else []) + (["%dh" % h] if d or h else []) + ["%dm" % m]
    return " ".join(parts)


def _cpu(cpuinfo):
    names = re.findall(r"^model name\s*:\s*(.+)$", cpuinfo, re.M)
    if not names:
        return ""
    n = names[0]
    for pat in (r"\((R|TM|tm|r)\)", r"\s+CPU\s+@.*$", r"\s+\d+-Core Processor$", r"\s+Processor$", r"\s+with Radeon.*$"):
        n = re.sub(pat, "", n)
    return "%s (%d)" % (" ".join(n.split()), len(names))


def _memory(meminfo):
    kb = dict((k, int(v)) for k, v in re.findall(r"^(\w+):\s+(\d+) kB", meminfo, re.M))
    total, avail = kb.get("MemTotal"), kb.get("MemAvailable")
    if not total or avail is None:
        return ""
    gib = 1024.0 * 1024.0
    return "%.1f GiB / %.1f GiB" % ((total - avail) / gib, total / gib)


def _parent_shell():
    try:
        with open("/proc/%d/comm" % os.getppid()) as f:
            return f.read().strip()
    except OSError:
        return os.path.basename(os.environ.get("SHELL", ""))


def _run(cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=1.5).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


_VENDORS = (("Advanced Micro Devices", "AMD"), ("NVIDIA", "NVIDIA"), ("Intel", "Intel"))


def _gpu(lspci):
    """GPU names from `lspci -mm`: vendor plus the marketing name in brackets."""
    names = []
    for line in lspci.splitlines():
        try:
            f = shlex.split(line)
        except ValueError:
            continue
        if len(f) < 4 or not re.search(r"VGA|3D|Display", f[1]):
            continue
        vendor = next((short for key, short in _VENDORS if key in f[2]), f[2].split(",")[0])
        m = re.search(r"\[([^\]]+)\]\s*$", f[3])
        model = (m.group(1) if m else f[3]).split(" / ")[0].strip()
        names.append(model if model.startswith(vendor) else vendor + " " + model)
    return ", ".join(names)


def _gib(kb):
    return kb / (1024.0 * 1024.0)


def _swap(meminfo):
    kb = dict((k, int(v)) for k, v in re.findall(r"^(\w+):\s+(\d+) kB", meminfo, re.M))
    total, free = kb.get("SwapTotal"), kb.get("SwapFree")
    if not total or free is None:
        return ""
    return "%.1f GiB / %.1f GiB" % (_gib(total - free), _gib(total))


def _disk(path):
    try:
        st = os.statvfs(path)
    except OSError:
        return ""
    total = st.f_blocks * st.f_frsize
    used = total - st.f_bfree * st.f_frsize
    if total <= 0:
        return ""
    g = 1024.0 ** 3
    return "%.0f GiB / %.0f GiB (%d%%)" % (used / g, total / g, round(100.0 * used / total))


def _ini(text, key):
    m = re.search(r"^\s*" + re.escape(key) + r"\s*=\s*(.+?)\s*$", text, re.M)
    return m.group(1).strip('"') if m else ""


def _font(kitty_conf):
    fam = re.search(r"^\s*font_family\s+(.+?)\s*$", kitty_conf, re.M)
    size = re.search(r"^\s*font_size\s+([\d.]+)", kitty_conf, re.M)
    if not fam:
        return ""
    return fam.group(1) + (" %g" % float(size.group(1)) if size else "")


def _displays(monitors_json):
    try:
        mons = json.loads(monitors_json)
    except ValueError:
        return ""
    return ", ".join("%dx%d@%dHz" % (m["width"], m["height"], round(m.get("refreshRate", 60))) for m in mons if "width" in m)


def _local_ip():
    # A UDP "connect" picks the outgoing interface; nothing is sent.
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sk:
            sk.connect(("192.0.2.1", 9))
            ip = sk.getsockname()[0]
        return "" if ip.startswith("127.") else ip
    except OSError:
        return ""


def sysinfo(root="/", env=None, shell=None, run=None):
    """[(label, value)] for the greeting; what cannot be read is left out."""
    env = os.environ if env is None else env
    run = run or _run
    rel = _read(root, "etc/os-release")
    m = re.search(r'^PRETTY_NAME="?([^"\n]*)"?', rel, re.M) or re.search(r'^NAME="?([^"\n]*)"?', rel, re.M)
    up = _read(root, "proc/uptime").split()
    wm = "Hyprland" if env.get("HYPRLAND_INSTANCE_SIGNATURE") else env.get("XDG_CURRENT_DESKTOP", "")
    term = "kitty" if env.get("KITTY_WINDOW_ID") else env.get("TERM_PROGRAM") or env.get("TERM", "")
    if shell is None:
        shell = _parent_shell()
    pkgs = []
    pkgdir = os.path.join(root, "var/lib/pacman/local")
    try:
        pkgs.append("%d (pacman)" % len([p for p in os.listdir(pkgdir) if os.path.isdir(os.path.join(pkgdir, p))]))
    except OSError:
        pass
    flat = set()
    home = env.get("HOME", "")
    for d in ["var/lib/flatpak/app"] + ([home.lstrip("/") + "/.local/share/flatpak/app"] if home else []):
        try:
            flat.update(os.listdir(os.path.join(root, d)))
        except OSError:
            pass
    if flat:
        pkgs.append("%d (flatpak)" % len(flat))
    host = _read(root, "sys/class/dmi/id/product_name").strip()
    if host.lower() in ("", "to be filled by o.e.m.", "system product name", "default string"):
        host = _read(root, "sys/class/dmi/id/board_name").strip()
    meminfo = _read(root, "proc/meminfo")
    gtk = _read(root, home.lstrip("/") + "/.config/gtk-3.0/settings.ini") if home else ""
    kitty = _read(root, home.lstrip("/") + "/.config/kitty/kitty.conf") if home and term == "kitty" else ""
    rows = [
        ("OS", m.group(1).strip() if m else ""),
        ("Host", host),
        ("Kernel", _read(root, "proc/sys/kernel/osrelease").strip()),
        ("Uptime", _uptime(float(up[0])) if up else ""),
        ("Packages", ", ".join(pkgs)),
        ("Shell", shell or ""),
        ("Display", _displays(run(["hyprctl", "monitors", "-j"])) if wm == "Hyprland" else ""),
        ("WM", wm),
        ("Theme", _ini(gtk, "gtk-theme-name")),
        ("Icons", _ini(gtk, "gtk-icon-theme-name")),
        ("Font", _font(kitty)),
        ("Terminal", term),
        ("CPU", _cpu(_read(root, "proc/cpuinfo"))),
        ("GPU", _gpu(run(["lspci", "-mm"]))),
        ("Memory", _memory(meminfo)),
        ("Swap", _swap(meminfo)),
        ("Disk (/)", _disk(root)),
        ("Local IP", _local_ip() if root == "/" else ""),
        ("Locale", env.get("LANG", "")),
    ]
    return [(k, v) for k, v in rows if v]


_ANSI = re.compile(r"\x1b\[[0-9;]*m")


def _visible(s):
    return len(_ANSI.sub("", s))


def _clip(s, width):
    return s if len(s) <= width else s[:max(0, width - 1)] + "…"


def greet_info(info, pal, color, width):
    """The lines beside the cat: user@host, a rule, label/value rows, swatches."""
    acc = _fg(_rgb(pal["accent"])) if color else ""
    dim = _fg(_rgb(pal["dim"])) if color else ""
    fg = _fg(_rgb(pal["fg"])) if color else ""
    reset = RESET if color else ""
    user = os.environ.get("USER") or os.environ.get("LOGNAME") or "user"
    title = _clip("%s@%s" % (user, socket.gethostname().split(".")[0]), width)
    out = [acc + title + reset, dim + "─" * len(title) + reset]
    for k, v in info:
        out.append(acc + k.ljust(10) + reset + fg + _clip(v, max(4, width - 10)) + reset)
    if color:
        # The terminal's own 16 colours, like other fetch tools.
        out.append("")
        out.append("".join("\x1b[3%dm███" % i for i in range(8)) + RESET)
        out.append("".join("\x1b[9%dm███" % i for i in range(8)) + RESET)
    return out


def greet_frame(cat_lines, cat_w, info_lines, cols):
    """Cat and info side by side when they fit, else the info under the cat."""
    info_w = max([_visible(l) for l in info_lines] or [0])
    if cat_w + 3 + info_w <= cols - 1:
        top = max(0, (len(cat_lines) - len(info_lines)) // 2)
        rows = max(len(cat_lines), top + len(info_lines))
        out = []
        for r in range(rows):
            left = cat_lines[r] if r < len(cat_lines) else ""
            left += " " * (cat_w - _visible(left))
            right = info_lines[r - top] if 0 <= r - top < len(info_lines) else ""
            out.append((left + "   " + right).rstrip())
        return out
    return [l.rstrip() for l in cat_lines] + [""] + info_lines


def live_frame(cat_lines, top, cat_w):
    """Redraws the cat in place (rows from `top`, 1-based) and puts the cursor
    back, leaving the info beside it and the prompt alone."""
    out = ["\x1b7"]
    for i, line in enumerate(cat_lines):
        out.append("\x1b[%d;1H%s%s" % (top + i, line, " " * max(0, cat_w - _visible(line))))
    out.append(RESET + "\x1b8")
    return "".join(out)


def _runtime_dir():
    return os.environ.get("XDG_RUNTIME_DIR") or "/tmp"


def greet_pidfile(shell_pid):
    return os.path.join(_runtime_dir(), "sxm-cat-greet.%d" % shell_pid)


def _cursor_row(fd):
    """The cursor's row (1-based) from the terminal, or 0."""
    import termios
    try:
        old = termios.tcgetattr(fd)
    except termios.error:
        return 0
    new = termios.tcgetattr(fd)
    new[3] &= ~(termios.ICANON | termios.ECHO)
    try:
        termios.tcsetattr(fd, termios.TCSANOW, new)
        os.write(fd, b"\x1b[6n")
        buf = b""
        end = time.monotonic() + 0.3
        while not buf.endswith(b"R") and time.monotonic() < end:
            r, _, _ = select.select([fd], [], [], max(0.0, end - time.monotonic()))
            if not r:
                break
            buf += os.read(fd, 32)
    finally:
        termios.tcsetattr(fd, termios.TCSANOW, old)
    m = re.search(rb"\x1b\[(\d+);\d+R", buf)
    return int(m.group(1)) if m else 0


def _animate_in_background(tty, top, cat_w, rows, pal, color, shell_pid):
    """Forks a process that keeps the cat turning; the shell hook stops it at
    the first command (see HOOKS["fish"]). It also stops when the shell is
    gone, the window is resized, or after half an hour."""
    if os.fork() != 0:
        return
    try:
        os.setsid()
        if os.fork() != 0:
            os._exit(0)
        fd = os.open(tty, os.O_WRONLY | os.O_NOCTTY)
        for n in (0, 1, 2):
            try:
                os.close(n)
            except OSError:
                pass
        pidfile = greet_pidfile(shell_pid)
        with open(pidfile, "w") as f:
            f.write(str(os.getpid()))
        stop = []
        signal.signal(signal.SIGTERM, lambda *_: stop.append(1))
        signal.signal(signal.SIGHUP, lambda *_: stop.append(1))
        size = os.get_terminal_size(fd)
        start = time.monotonic()
        fps, speed = 12, 60.0
        while not stop and time.monotonic() - start < 1800:
            t = time.monotonic() - start
            try:
                os.kill(shell_pid, 0)
                if os.get_terminal_size(fd) != size:
                    break
            except OSError:
                break
            frame = live_frame(spin_frame((25 + t * speed) % 360, cat_w, rows, pal, color), top, cat_w)
            if stop:
                break
            os.write(fd, frame.encode())
            time.sleep(max(0.0, 1.0 / fps - (time.monotonic() - start - t)))
        try:
            if open(pidfile).read().strip() == str(os.getpid()):
                os.unlink(pidfile)
        except OSError:
            pass
    finally:
        os._exit(0)


def greet(pal, color, animate, live=False):
    term = shutil.get_terminal_size((80, 24))
    info = greet_info(sysinfo(), pal, color, 52)
    rows = max(10, min(len(info), term.lines - 4))
    cat_w = min(int(rows * 2.2), term.columns - 2)
    side = term.columns - 1 - cat_w - 3
    if side < 30:
        rows = max(8, min(14, term.lines - 4))
        cat_w = min(int(rows * 2.2), term.columns - 2)
        side = term.columns - 1 - cat_w - 3
    info = greet_info(sysinfo(), pal, color, max(20, min(52, side if side >= 30 else term.columns - 2)))

    def frame(deg):
        return greet_frame(spin_frame(deg, cat_w, rows, pal, color), cat_w, info, term.columns)

    out = sys.stdout
    if animate:
        # One quick turn, ending face-on like the still.
        seconds, fps = 1.2, 30
        out.write("\x1b[?25l")
        start = time.monotonic()
        first = True
        lines = []
        try:
            while True:
                t = time.monotonic() - start
                if t >= seconds:
                    break
                lines = frame(25 + 360 * (t / seconds) ** 0.6)
                if not first:
                    out.write("\x1b[%dA\r" % len(lines))
                out.write("\n".join(l + "\x1b[K" for l in lines) + "\n")
                out.flush()
                first = False
                time.sleep(max(0.0, 1.0 / fps - (time.monotonic() - start - t)))
            lines = frame(25)
            if not first:
                out.write("\x1b[%dA\r" % len(lines))
            out.write("\n".join(l + "\x1b[K" for l in lines) + "\n")
        except KeyboardInterrupt:
            live = False
        finally:
            out.write(RESET + "\x1b[?25h")
            out.flush()
        if live and lines:
            try:
                tty = os.ttyname(out.fileno())
                fd = os.open(tty, os.O_RDWR | os.O_NOCTTY)
                try:
                    row = _cursor_row(fd)
                finally:
                    os.close(fd)
                # The cat's rows: from the first greeting line down.
                top = row - len(lines)
                if row and top >= 1:
                    _animate_in_background(tty, top, cat_w, rows, pal, color, os.getppid())
            except OSError:
                pass
        return 0
    out.write("\n".join(frame(25)) + "\n")
    return 0


# ---------------------------------------------------------------- palette

def palette_path():
    cache = os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache")
    return os.path.join(cache, "sxmshell", "palette.json")


def load_palette(path=None):
    pal = dict(DEFAULT_PALETTE)
    try:
        with open(path or palette_path(), encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        return pal
    for k in DEFAULT_PALETTE:
        v = data.get(k)
        if isinstance(v, str) and HEX.match(v):
            pal[k] = v
    return pal


# ---------------------------------------------------------------- timeline

def _bump(t, start, length):
    """0 -> 1 -> 0 over [start, start + length]."""
    if start <= t <= start + length:
        return math.sin(math.pi * (t - start) / length)
    return 0.0


def idle_pose(t):
    """A 12 s loop: blinks at 3.6, 7.6 and 11.6 s, the left ear twitches at
    5 s and the right at 9 s, a glance right at 6.4 s and left at 10 s."""
    u = t % 12.0
    blink = max(_bump(u % 4.0, 3.6, 0.3), 0.0)
    blink = 1.0 if blink > 0.85 else blink
    earL = -18.0 * _bump(u, 5.0, 0.25) + 8.0 * _bump(u, 5.25, 0.25)
    earR = 16.0 * _bump(u, 9.0, 0.3)
    look = 0.0
    if 6.4 <= u <= 8.4:
        look = min(1.0, (u - 6.4) / 0.25, (8.4 - u) / 0.25)
    elif 10.0 <= u <= 11.0:
        look = -min(1.0, (u - 10.0) / 0.25, (11.0 - u) / 0.25)
    return Pose(blink=blink, earL=earL, earR=earR, look=look)


# ---------------------------------------------------------------- moods

def reaction(status, seconds, long=30):
    """What the cat does after a command: ("sad", caption) when it failed
    (not Ctrl+C), ("happy", caption) when a long one succeeded, else None."""
    status = int(status)
    if status == 130:
        return None
    if status != 0:
        return ("sad", "exit %d" % status)
    seconds = int(float(seconds))
    if seconds < long:
        return None
    h, rest = divmod(seconds, 3600)
    m, s = divmod(rest, 60)
    took = "%dh %dm" % (h, m) if h else "%dm %ds" % (m, s) if m else "%ds" % s
    return ("happy", "done in " + took)


def mood_pose(mood, t):
    """sad: the ears droop and the eyes half close; happy: a squint and an
    ear wiggle."""
    if mood == "sad":
        k = min(1.0, t / 0.4)
        return Pose(blink=0.45 * k + 0.05 * math.sin(t * 3.0) * k, earL=-26.0 * k, earR=26.0 * k, look=0.0)
    squint = 1.0 if 0.2 <= (t % 1.2) <= 0.6 else 0.0
    wiggle = 12.0 * math.sin(t * 14.0) * max(0.0, 1.0 - t / 1.5)
    return Pose(blink=squint, earL=wiggle, earR=-wiggle, look=0.0)


HOOKS = {
    "bash": r"""# sxm-cat: the cat reacts to commands (eval "$(sxm-cat --hook bash)")
__sxm_cat_prompt() {
    local s=$?
    if [ -n "${__sxm_cat_start-}" ] && [ "${SXM_CAT_REACT:-1}" != 0 ]; then
        sxm-cat --react "$s" "$((SECONDS - __sxm_cat_start))"
    fi
    unset __sxm_cat_start
    return $s
}
PS0="${PS0-}\${__sxm_cat_none[__sxm_cat_start=SECONDS]}"
PROMPT_COMMAND="__sxm_cat_prompt${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
""",
    "zsh": r"""# sxm-cat: the cat reacts to commands (eval "$(sxm-cat --hook zsh)")
autoload -Uz add-zsh-hook
__sxm_cat_preexec() { __sxm_cat_start=$SECONDS }
__sxm_cat_precmd() {
    local s=$?
    if [[ -n ${__sxm_cat_start-} && ${SXM_CAT_REACT:-1} != 0 ]]; then
        sxm-cat --react $s $(( SECONDS - __sxm_cat_start ))
    fi
    unset __sxm_cat_start
}
add-zsh-hook preexec __sxm_cat_preexec
add-zsh-hook precmd __sxm_cat_precmd
""",
    "fish": r"""# sxm-cat: the cat reacts to commands (sxm-cat --hook fish | source)
# The first command (an empty line too) stops the greeting's turning cat.
function __sxm_cat_greet_stop --on-event fish_preexec --on-event fish_postexec
    set -l dir $XDG_RUNTIME_DIR
    test -n "$dir"; or set dir /tmp
    set -l f "$dir/sxm-cat-greet.$fish_pid"
    if test -e $f
        read -l p <$f
        test -n "$p"; and kill $p 2>/dev/null
        rm -f $f
    end
    functions -e __sxm_cat_greet_stop
end
function __sxm_cat_react --on-event fish_postexec
    set -l s $status
    # An empty line fires the event too.
    if test -n (string trim -- "$argv[1]"); and test "$SXM_CAT_REACT" != 0
        sxm-cat --react $s (math --scale=0 "$CMD_DURATION / 1000")
    end
end
""",
}


def hook(shell):
    if shell not in HOOKS:
        raise ValueError("no hook for " + shell)
    return HOOKS[shell]


# ---------------------------------------------------------------- main

def _size(arg, spin):
    if arg:
        c, r = arg.lower().split("x")
        return max(10, int(c)), max(6, int(r))
    term = shutil.get_terminal_size((80, 24))
    rows = max(6, min(term.lines - 2, 30))
    cols = min(term.columns - 1, int(rows * (2.2 if spin else 1.7)))
    return max(10, cols), rows


def main(argv=None):
    ap = argparse.ArgumentParser(prog="sxm-cat", description="The SxM cat in the terminal.")
    ap.add_argument("--spin", action="store_true", help="turn the logo in 3D")
    ap.add_argument("--once", action="store_true", help="print one still frame and exit")
    ap.add_argument("--size", help="COLSxROWS (default: fits the terminal)")
    ap.add_argument("--fps", type=float, default=0, help="frames per second (default 15 spin, 12 idle)")
    ap.add_argument("--speed", type=float, default=90, help="spin: degrees per second")
    ap.add_argument("--seconds", type=float, default=0, help="stop after this long (default: until Ctrl+C)")
    ap.add_argument("--no-color", action="store_true", help="plain characters")
    ap.add_argument("--react", nargs=2, metavar=("STATUS", "SECONDS"),
                    help="after a command: sad on failure, happy after a long success (see --hook)")
    ap.add_argument("--long", type=float, default=float(os.environ.get("SXM_CAT_LONG", 30)),
                    help="seconds that count as a long command (default 30, or $SXM_CAT_LONG)")
    ap.add_argument("--hook", choices=sorted(HOOKS), help="print the shell code that runs --react")
    ap.add_argument("--live", action="store_true",
                    help="with --greet: keep turning until the first command ($SXM_CAT_GREET_LIVE=0 turns it off)")
    ap.add_argument("--greet", action="store_true",
                    help="new terminal: the 3D cat turns once beside system info "
                         "($SXM_CAT_GREET=0 turns it off, $SXM_CAT_GREET_SPIN=0 keeps it still)")
    args = ap.parse_args(argv)

    if args.greet:
        if os.environ.get("SXM_CAT_GREET") == "0":
            return 0
        color = not args.no_color and os.environ.get("NO_COLOR") is None
        animate = sys.stdout.isatty() and os.environ.get("SXM_CAT_GREET_SPIN") != "0"
        live = args.live and os.environ.get("SXM_CAT_GREET_LIVE") != "0"
        return greet(load_palette(), color, animate, live)

    if args.hook:
        sys.stdout.write(hook(args.hook))
        return 0
    caption = ""
    mood = None
    if args.react:
        try:
            r = reaction(args.react[0], args.react[1], args.long)
        except ValueError:
            return 2
        if r is None:
            return 0
        mood, caption = r
        if not args.size:
            args.size = "22x8"
        if not args.seconds:
            args.seconds = 1.2

    cols, rows = _size(args.size, args.spin)
    pal = load_palette()
    color = not args.no_color and os.environ.get("NO_COLOR") is None

    def frame(t):
        if args.spin:
            return spin_frame((t * args.speed + 25) % 360, cols, rows, pal, color)
        if mood:
            return render(mood_pose(mood, t), cols, rows, pal, color) + [caption.center(cols).rstrip()]
        return render(idle_pose(t), cols, rows, pal, color)

    if args.once:
        # A mood's still shows how it ends (drooped ears, the squint).
        sys.stdout.write("\n".join(frame(0.5 if mood == "happy" else 1.0 if mood else 0)) + "\n")
        return 0

    fps = args.fps or (15 if args.spin else 12)
    out = sys.stdout
    stop = []
    signal.signal(signal.SIGTERM, lambda *_: stop.append(1))
    out.write("\x1b[?25l")
    start = time.monotonic()
    first = True
    try:
        while not stop:
            t = time.monotonic() - start
            if args.seconds and t >= args.seconds:
                break
            lines = frame(t)
            if not first:
                out.write("\x1b[%dA\r" % len(lines))
            out.write("\n".join(lines) + "\n")
            out.flush()
            first = False
            time.sleep(max(0.0, 1.0 / fps - (time.monotonic() - start - t)))
    except KeyboardInterrupt:
        pass
    finally:
        out.write(RESET + "\x1b[?25h")
        out.flush()
    return 0


if __name__ == "__main__":
    sys.exit(main())
