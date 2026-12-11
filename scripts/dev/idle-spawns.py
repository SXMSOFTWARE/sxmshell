#!/usr/bin/env python3
"""Count the processes the running shell starts while the desktop sits idle.

    python3 scripts/dev/idle-spawns.py [SECONDS]      (default 60)

Leave the desktop alone while it runs. It watches the Quickshell process
(`qs` running the sxmshell config) and every process below it, notes each
new one with its command line, and prints how many started, per command,
scaled to one minute. Run it before and after a change to see what the
change saved. Short-lived processes can slip between two looks (every
5 ms), so the count is a floor; the per-command split is what matters.

No root, no eBPF: it only reads /proc.
"""
import os
import sys
import time
from collections import Counter


def shell_pid():
    for pid in os.listdir("/proc"):
        if not pid.isdigit():
            continue
        try:
            with open(f"/proc/{pid}/cmdline", "rb") as f:
                argv = f.read().split(b"\0")
        except OSError:
            continue
        name = os.path.basename(argv[0]).decode(errors="replace")
        if name in ("qs", "quickshell") and b"sxmshell" in b" ".join(argv):
            return int(pid)
    return None


def children(pid):
    out = []
    try:
        for tid in os.listdir(f"/proc/{pid}/task"):
            try:
                with open(f"/proc/{pid}/task/{tid}/children") as f:
                    out.extend(int(c) for c in f.read().split())
            except OSError:
                pass
    except OSError:
        pass
    return out


def describe(pid):
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            argv = [a.decode(errors="replace") for a in f.read().split(b"\0") if a]
    except OSError:
        argv = []
    if not argv:
        try:
            with open(f"/proc/{pid}/comm") as f:
                return f.read().strip()
        except OSError:
            return "?"
    # "sh -c '...'" and "sh script.sh": name what actually runs.
    if os.path.basename(argv[0]) in ("sh", "bash", "dash") and len(argv) > 1:
        if argv[1] == "-c" and len(argv) > 2:
            return "sh -c " + argv[2].split()[0] if argv[2].split() else "sh -c"
        return "sh " + os.path.basename(argv[1])
    return os.path.basename(argv[0])


def main():
    seconds = float(sys.argv[1]) if len(sys.argv) > 1 else 60.0
    root = shell_pid()
    if root is None:
        sys.exit("No running SxMshell (qs -c sxmshell) found.")
    seen = set()
    stack = [root]
    while stack:
        p = stack.pop()
        for c in children(p):
            if c not in seen:
                seen.add(c)
                stack.append(c)
    started = Counter()
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        stack = [root]
        while stack:
            p = stack.pop()
            for c in children(p):
                if c not in seen:
                    seen.add(c)
                    started[describe(c)] += 1
                stack.append(c)
        time.sleep(0.005)
    total = sum(started.values())
    scale = 60.0 / seconds
    print(f"SxMshell (pid {root}) started {total} processes in {seconds:g} s"
          f" ({total * scale:.0f} a minute):")
    for cmd, n in started.most_common():
        print(f"  {n * scale:6.1f}/min  {cmd}")


if __name__ == "__main__":
    main()
