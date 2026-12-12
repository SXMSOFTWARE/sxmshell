#!/usr/bin/env python3
"""Looks for passwords, keys and tokens that should never be in the
repository. Prints where and what kind, never the value itself.

    scripts/dev/secret-scan.py             the files git tracks (lint runs this)
    scripts/dev/secret-scan.py --history   every commit on every branch
    scripts/dev/secret-scan.py FILE...     these files

Exit 0 nothing found, 1 something found. A line that must stay as it is (a
test that feeds fake keys to the bug report's masking, for example) ends
with the marker "secret-scan: allow".
"""
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ALLOW = "secret-scan: allow"

RULES = [
    ("private key", re.compile(r"-----BEGIN (?:RSA |EC |DSA |OPENSSH |PGP |ENCRYPTED )?PRIVATE KEY(?: BLOCK)?-----")),
    ("GitHub token", re.compile(r"\b(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{40,})\b")),
    ("GitLab token", re.compile(r"\bglpat-[A-Za-z0-9_-]{20,}\b")),
    ("AWS access key", re.compile(r"\b(?:AKIA|ASIA)[A-Z0-9]{16}\b")),
    ("Google API key", re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b")),
    ("Slack token", re.compile(r"\bxox[abposr]-[A-Za-z0-9-]{10,}\b")),
    ("Discord webhook or token", re.compile(r"discord(?:app)?\.com/api/webhooks/\d+/[A-Za-z0-9_-]{20,}|\b[MN][A-Za-z\d]{23,25}\.[\w-]{6}\.[\w-]{27,}\b")),
    ("Telegram bot token", re.compile(r"\b\d{8,10}:AA[A-Za-z0-9_-]{33}\b")),
    ("OpenAI or Anthropic key", re.compile(r"\bsk-(?:ant-|proj-)?[A-Za-z0-9_-]{32,}\b")),
    ("Stripe key", re.compile(r"\b(?:sk|rk)_live_[A-Za-z0-9]{20,}\b")),
    ("JSON web token", re.compile(r"\beyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b")),
    ("password in a URL", re.compile(r"\b[a-z][a-z0-9+.-]*://[^\s/:@'\"]+:[^\s/@'\"$]{3,}@[\w.-]+")),
    ("password or secret set to a value", re.compile(
        r"(?i)\b(?:password|passwd|secret|api[_-]?key|access[_-]?token|auth[_-]?token|client[_-]?secret)\b[\"']?\s*[:=]\s*[\"']((?=[^\"'\s]*[\d_\-!@#%^&*+=.,/])[^\"'\s$<>{}()]{8,})[\"']")),
]

# Values that are placeholders, not secrets.
PLACEHOLDER = re.compile(r"(?i)^(?:x+|\*+|changeme|example\w*|your[_-]?\w*|placeholder|dummy\w*|test\w*|fake\w*|hidden|<hidden>|redacted)$")
# Binary and generated files are skipped.
SKIP_EXT = {".png", ".jpg", ".jpeg", ".gif", ".webp", ".ico", ".wav", ".ogg", ".mp3", ".mp4", ".ttf", ".otf", ".woff", ".woff2", ".bundle", ".pdf", ".zip", ".gz"}


def findings(text):
    """(line number, rule name) for every hit in a text."""
    out = []
    for n, line in enumerate(text.splitlines(), 1):
        if ALLOW in line:
            continue
        for name, pat in RULES:
            m = pat.search(line)
            if not m:
                continue
            if m.groups() and m.group(1) and PLACEHOLDER.match(m.group(1)):
                continue
            out.append((n, name))
    return out


def scan_files(paths):
    hits = []
    for p in paths:
        if os.path.splitext(p)[1].lower() in SKIP_EXT:
            continue
        try:
            with open(os.path.join(ROOT, p), encoding="utf-8", errors="replace") as f:
                text = f.read()
        except (OSError, IsADirectoryError):
            continue
        for n, name in findings(text):
            hits.append("%s:%d: %s" % (p, n, name))
    return hits


def scan_history():
    """Every added line of every commit reachable from any ref."""
    log = subprocess.run(
        ["git", "-C", ROOT, "log", "--all", "-p", "--no-color", "--no-ext-diff", "--format=commit %H", "--unified=0"],
        capture_output=True, text=True, errors="replace", check=True).stdout
    hits, seen = [], set()
    commit = path = ""
    for line in log.splitlines():
        if line.startswith("commit "):
            commit = line[7:19]
        elif line.startswith("+++ "):
            path = line[6:] if line.startswith("+++ b/") else line[4:]
        elif line.startswith("+") and not line.startswith("+++"):
            if os.path.splitext(path)[1].lower() in SKIP_EXT:
                continue
            for _, name in findings(line[1:]):
                key = (path, name, line)
                if key in seen:
                    continue
                seen.add(key)
                hits.append("%s %s: %s" % (commit, path, name))
    return hits


def main(argv):
    if "--history" in argv:
        hits = scan_history()
    elif argv:
        hits = scan_files(argv)
    else:
        files = subprocess.run(["git", "-C", ROOT, "ls-files", "-z"], capture_output=True, text=True, check=True).stdout
        hits = scan_files([f for f in files.split("\0") if f])
    for h in hits:
        print(h)
    if hits:
        print("secret-scan: %d possible secret(s). Remove them, or end the line with '%s' if it is a fake one." % (len(hits), ALLOW), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
