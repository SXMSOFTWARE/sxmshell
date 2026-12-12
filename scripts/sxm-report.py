#!/usr/bin/env python3
"""SxMshell bug report: the shell's, SxMcellar's and the system's logs in one
text file, with passwords, tokens, addresses and your user name hidden.

    sxm-report.py              write the report, copy it, print where it is
    sxm-report.py --no-copy    write it only
    sxm-report.py --stdout     print it instead of writing a file

Settings -> About -> Bug report runs it. Nothing is uploaded anywhere: you
send the file (or paste what was copied) yourself. The last lines of stdout
are machine-readable for the shell:
    saved<TAB>path<TAB>bytes
    copied<TAB>1|0
"""
import datetime
import glob
import json
import os
import re
import shutil
import socket
import subprocess
import sys

HOME = os.path.expanduser("~")
CONFIG_HOME = os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config")
CACHE = os.environ.get("XDG_CACHE_HOME") or os.path.join(HOME, ".cache")
RUNTIME = os.environ.get("XDG_RUNTIME_DIR") or "/run/user/%d" % os.getuid()
SHELL_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(CACHE, "sxmshell", "reports")
CELLAR_LOGS = os.path.join(os.environ.get("SXM_CELLAR_CACHE") or os.path.join(CACHE, "sxmshell"), "cellar", "logs")

# The whole report stays small enough to paste into a chat.
MAX_BYTES = 120_000
KEEP_REPORTS = 5

# --- hiding what is personal -------------------------------------------------

SECRET_KEYS = r"(?:pass(?:word|wd|phrase)?|psk|token|secret|api[_-]?key|apikey|auth(?:orization)?|cookie|session[_-]?id|private[_-]?key|client[_-]?secret|bearer)"
# The same names with something in front: access_token, x-api-key, GITHUB_TOKEN.
SECRET_NAME = r"(?:[A-Za-z0-9]+[_-])*" + SECRET_KEYS
_RULES = [
    # A whole private key, however many lines.
    (re.compile(r'-----BEGIN [A-Z0-9 ]*PRIVATE KEY(?: BLOCK)?-----.*?(?:-----END [A-Z0-9 ]*PRIVATE KEY(?: BLOCK)?-----|\Z)', re.S), '<private key>'),
    # Tokens with a known shape, however short: GitHub, GitLab, AWS, Google,
    # Slack, OpenAI/Anthropic, Stripe, JSON web tokens.
    (re.compile(r'\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|glpat-[A-Za-z0-9_-]{16,}|(?:AKIA|ASIA)[A-Z0-9]{16}'
                r'|AIza[0-9A-Za-z_-]{30,}|xox[abposr]-[A-Za-z0-9-]{8,}|sk-(?:ant-|proj-)?[A-Za-z0-9_-]{16,}|(?:sk|rk|pk)_(?:live|test)_[A-Za-z0-9]{12,}'
                r'|eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,})'), '<hidden>'),
    # https://user:password@host and https://token@host: the address stays.  # secret-scan: allow
    (re.compile(r'(?i)\b([a-z][a-z0-9+.-]*://)[^\s/@"\']+@'), r'\1<hidden>@'),
    (re.compile(r'(?i)\b(bearer|basic)\s+[A-Za-z0-9._~+/=-]{8,}'), r'\1 <hidden>'),
    # "password": "x"   password=x   token: x   Authorization: Bearer x
    (re.compile(r'(?i)("?\b' + SECRET_NAME + r'"?\s*[:=]\s*)"[^"]*"'), r'\1"<hidden>"'),
    (re.compile(r'(?i)\b(' + SECRET_NAME + r')(\s*[:=]\s*)(?!<hidden>)[^\s,;&"\'}]+'), r'\1\2<hidden>'),
    # URLs: keep the address, hide the query (keys, sessions)
    (re.compile(r'(https?://[^\s?#"\']+)\?[^\s"\']*'), r'\1?<hidden>'),
    (re.compile(r'(?i)\b[\w.+-]+@[\w-]+(?:\.[\w-]+)+\b'), '<email>'),
    (re.compile(r'\b(?:[0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}\b'), '<mac>'),
    (re.compile(r'\b(?!127\.0\.0\.1\b)(?!0\.0\.0\.0\b)(?:25[0-5]|2[0-4]\d|1?\d?\d)(?:\.(?:25[0-5]|2[0-4]\d|1?\d?\d)){3}\b'), '<ip>'),
    (re.compile(r'\b(?:[0-9a-fA-F]{1,4}:){3,7}[0-9a-fA-F]{1,4}\b'), '<ip>'),
    (re.compile(r"(?i)(ssid[\s:=]+)('[^']*'|\"[^\"]*\"|\S+)"), r'\1<wifi>'),
    # long random-looking strings: keys and tokens
    (re.compile(r'\b(?=[A-Za-z0-9_-]*\d)(?=[A-Za-z0-9_-]*[A-Za-z])[A-Za-z0-9_-]{32,}\b'), '<hidden>'),
]


def mask(text, user=None, host=None, home=None):
    """Hides passwords, tokens, e-mail, IP and MAC addresses, Wi-Fi names,
    the home folder, the user name and the computer's name."""
    user = os.environ.get("USER", "") if user is None else user
    host = socket.gethostname() if host is None else host
    home = HOME if home is None else home
    s = str(text)
    if home and home not in ("/", "/root"):
        s = s.replace(home, "~")
    for pat, rep in _RULES:
        s = pat.sub(rep, s)
    for word, rep in ((user, "<user>"), (host, "<host>")):
        if word and len(word) >= 3 and word not in ("root", "localhost", "user", "archlinux"):
            s = re.sub(r"(?<![\w.-])" + re.escape(word) + r"(?![\w-])", rep, s)
    return s


# config.json: what is yours, not a setting, is left out.
CONFIG_HIDE = {
    ("weather", "location"), ("phone", "device"), ("session", "displayName"), ("session", "avatar"),
    ("calendar", "eventFolders"), ("widgets", "instances"), ("widgets", "lock"), ("notes",),
    ("tools", "profile"), ("launcher", "favorites"), ("clipboard", "pins"),
}


def mask_config(data):
    def walk(o, path):
        if isinstance(o, dict):
            out = {}
            for k, v in o.items():
                p = path + (k,)
                if p in CONFIG_HIDE or (len(p) == 1 and (k,) in CONFIG_HIDE):
                    out[k] = "<hidden>"
                elif re.fullmatch(SECRET_KEYS, k, re.I):
                    out[k] = "<hidden>"
                else:
                    out[k] = walk(v, p)
            return out
        if isinstance(o, list):
            return [walk(v, path) for v in o]
        return o
    return walk(data, ())


# --- collecting --------------------------------------------------------------

def run(cmd, timeout=8):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return (r.stdout or "") + (r.stderr or "")
    except (OSError, subprocess.SubprocessError) as e:
        return "(could not run %s: %s)" % (cmd[0], e.__class__.__name__)


def have(cmd):
    return shutil.which(cmd) is not None


def tail(text, lines):
    t = text.splitlines()
    cut = len(t) - lines
    return ("(%d earlier lines left out)\n" % cut if cut > 0 else "") + "\n".join(t[-lines:])


def tail_file(path, lines):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return tail(f.read(), lines)
    except OSError as e:
        return "(could not read: %s)" % e.__class__.__name__


def newest(pattern, n=1):
    files = [f for f in glob.glob(pattern) if os.path.isfile(f)]
    files.sort(key=lambda f: os.path.getmtime(f), reverse=True)
    return files[:n]


def os_name():
    try:
        with open("/etc/os-release", encoding="utf-8") as f:
            for line in f:
                if line.startswith("PRETTY_NAME="):
                    return line.split("=", 1)[1].strip().strip('"')
    except OSError:
        pass
    return "unknown"


def shell_version():
    v = "unknown"
    try:
        with open(os.path.join(SHELL_DIR, "VERSION"), encoding="utf-8") as f:
            v = f.read().strip()
    except OSError:
        pass
    if os.path.isdir(os.path.join(SHELL_DIR, ".git")) and have("git"):
        branch = run(["git", "-C", SHELL_DIR, "rev-parse", "--abbrev-ref", "HEAD"]).strip()
        commit = run(["git", "-C", SHELL_DIR, "rev-parse", "--short", "HEAD"]).strip()
        dirty = run(["git", "-C", SHELL_DIR, "status", "--porcelain", "--untracked-files=no"]).strip()
        v += " (%s %s%s)" % (branch, commit, ", changed files" if dirty else "")
    return v


def section_system():
    lines = [
        "SxMshell:    " + shell_version(),
        "System:      " + os_name(),
        "Kernel:      " + os.uname().release,
        "Session:     %s, %s" % (os.environ.get("XDG_SESSION_TYPE", "?"), os.environ.get("XDG_CURRENT_DESKTOP", "?")),
        "Quickshell:  " + (run(["qs", "--version"]).strip().splitlines() or ["?"])[0] if have("qs") else "Quickshell:  not found",
        "Hyprland:    " + (run(["hyprctl", "version"]).strip().splitlines() or ["?"])[0] if have("hyprctl") else "Hyprland:    not found",
        "Language:    " + os.environ.get("LANG", "?"),
    ]
    if have("lspci"):
        gpus = [l.split(": ", 1)[-1] for l in run(["lspci"]).splitlines() if re.search(r"VGA|3D|Display", l)]
        lines.append("GPU:         " + ("; ".join(gpus) or "?"))
    if have("hyprctl"):
        mons = run(["hyprctl", "monitors", "-j"])
        try:
            lines.append("Monitors:    " + ", ".join("%s %dx%d@%.0f scale %s" % (m["name"], m["width"], m["height"], m["refreshRate"], m["scale"]) for m in json.loads(mons)))
        except (ValueError, KeyError, TypeError):
            pass
    return "\n".join(lines)


def section_doctor():
    doctor = os.path.join(SHELL_DIR, "scripts", "sxmshell-doctor.sh")
    if not os.path.exists(doctor):
        return "(sxmshell-doctor not found)"
    out = run(["sh", doctor, "--plain"], timeout=30)
    lines = out.strip().splitlines()
    problems = [l for l in lines if l.startswith(("warn", "fail"))]
    rest = [l for l in lines if l not in problems]
    return ("Problems:\n" + "\n".join(problems) if problems else "No problems.") + "\n\nPassing:\n" + "\n".join(rest)


def section_shell_log():
    if have("qs"):
        out = run(["qs", "log", "-c", "sxmshell"], timeout=10)
        if out.strip() and "could not run" not in out and "error" not in out.lower()[:80]:
            return tail(out, 400)
    logs = newest(os.path.join(RUNTIME, "quickshell", "by-id", "*", "log.log"))
    if logs:
        return tail_file(logs[0], 400)
    if have("journalctl"):
        return tail(run(["journalctl", "--user", "-b", "--no-pager", "-o", "short-iso", "-t", "quickshell", "-t", "qs"]), 300)
    return "(no shell log found)"


def section_hyprland_log():
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    logs = newest(os.path.join(RUNTIME, "hypr", sig or "*", "hyprland.log"))
    if not logs:
        return "(no Hyprland log found)"
    text = tail_file(logs[0], 4000)
    errors = [l for l in text.splitlines() if re.search(r"\b(ERR|CRIT|error|warn)", l, re.I)]
    return "Errors and warnings (last 150):\n" + "\n".join(errors[-150:]) + "\n\nLast lines:\n" + tail(text, 80)


def section_cellar():
    if not os.path.isdir(CELLAR_LOGS):
        return "(SxMcellar has no logs yet)"
    parts = []
    for f in newest(os.path.join(CELLAR_LOGS, "*.log"), 4):
        stamp = datetime.datetime.fromtimestamp(os.path.getmtime(f)).strftime("%Y-%m-%d %H:%M")
        parts.append("--- %s (%s)\n%s" % (os.path.basename(f), stamp, tail_file(f, 150)))
    return "\n\n".join(parts) or "(SxMcellar has no logs yet)"


def section_journal():
    if not have("journalctl"):
        return "(journalctl not found)"
    return tail(run(["journalctl", "--user", "-b", "-p", "warning", "--no-pager", "-o", "short-iso"], timeout=15), 120)


def section_config():
    path = os.path.join(CONFIG_HOME, "sxmshell", "config.json")
    try:
        with open(path, encoding="utf-8") as f:
            raw = f.read()
    except OSError:
        return "(no config.json)"
    try:
        return json.dumps(mask_config(json.loads(raw)), indent=1, ensure_ascii=False)
    except ValueError as e:
        return "(config.json is not valid JSON: %s)" % e


SECTIONS = [
    ("System", section_system),
    ("sxmshell-doctor", section_doctor),
    ("Shell log", section_shell_log),
    ("SxMcellar logs", section_cellar),
    ("Hyprland log", section_hyprland_log),
    ("User journal (warnings, this boot)", section_journal),
    ("Settings (config.json, personal things left out)", section_config),
]


def build(sections=None, **mask_args):
    now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    out = ["SxMshell bug report, %s" % now,
           "Passwords, keys, tokens, e-mail/IP/MAC addresses, Wi-Fi names, the user and computer names are hidden.", ""]
    for title, fn in sections or SECTIONS:
        try:
            body = fn()
        except Exception as e:  # one broken section never stops the report
            body = "(this part failed: %s)" % e.__class__.__name__
        out.append("=" * 8 + " " + title + " " + "=" * 8)
        out.append(mask(body, **mask_args).rstrip())
        out.append("")
    text = "\n".join(out)
    if len(text.encode("utf-8")) > MAX_BYTES:
        text = text.encode("utf-8")[:MAX_BYTES].decode("utf-8", "ignore") + "\n(report cut at %d KB)\n" % (MAX_BYTES // 1000)
    return text


def prune(folder, keep):
    files = sorted(glob.glob(os.path.join(folder, "sxmshell-report-*.txt")), reverse=True)
    for f in files[keep:]:
        try:
            os.remove(f)
        except OSError:
            pass


def main(argv):
    text = build()
    if "--stdout" in argv:
        sys.stdout.write(text)
        return 0
    # Only you can read the reports, even on a computer others use too.
    os.makedirs(OUT_DIR, mode=0o700, exist_ok=True)
    try:
        os.chmod(OUT_DIR, 0o700)
    except OSError:
        pass
    path = os.path.join(OUT_DIR, "sxmshell-report-%s.txt" % datetime.datetime.now().strftime("%Y%m%d-%H%M%S"))
    # Created private (0600), not made private after the text is in it.
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write(text)
    prune(OUT_DIR, KEEP_REPORTS)
    copied = 0
    if "--no-copy" not in argv and have("wl-copy"):
        try:
            subprocess.run(["wl-copy", "--type", "text/plain"], input=text, text=True, timeout=5, check=True)
            copied = 1
        except (OSError, subprocess.SubprocessError):
            copied = 0
    print("saved\t%s\t%d" % (path, len(text.encode("utf-8"))))
    print("copied\t%d" % copied)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
