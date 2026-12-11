#!/usr/bin/env python3
"""How much memory the running shell holds over time.

    python3 scripts/dev/shell-mem.py [SECONDS] [--every S] [--pid PID] [--csv FILE]

Defaults: 600 seconds, a sample every 10 s. It reads /proc/PID/status (RSS)
and /proc/PID/smaps_rollup (PSS: shared libraries split between the
processes that use them, the fairer number) of the Quickshell process that
runs the sxmshell config, and prints each sample and then the lowest,
average and highest PSS. Run it with the desktop idle, before and after a
change, and once with Settings -> System -> Memory use on each profile.

No root needed: it only reads /proc.
"""
import argparse
import os
import re
import sys
import time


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


def field(text, name):
    m = re.search(r"^" + name + r":\s+(\d+)\s*kB", text, re.M)
    return int(m.group(1)) if m else -1


def sample(pid):
    """(rss_kib, pss_kib); pss is -1 where smaps_rollup is missing."""
    with open(f"/proc/{pid}/status") as f:
        rss = field(f.read(), "VmRSS")
    try:
        with open(f"/proc/{pid}/smaps_rollup") as f:
            pss = field(f.read(), "Pss")
    except OSError:
        pss = -1
    return rss, pss


def mb(kib):
    return f"{kib / 1024:.1f} MB" if kib >= 0 else "?"


def main(argv=None):
    ap = argparse.ArgumentParser(description="Sample the shell's memory over time.")
    ap.add_argument("seconds", nargs="?", type=float, default=600)
    ap.add_argument("--every", type=float, default=10)
    ap.add_argument("--pid", type=int, default=0)
    ap.add_argument("--csv", default="")
    a = ap.parse_args(argv)

    pid = a.pid or shell_pid()
    if not pid:
        print("sxmshell is not running (no qs/quickshell process with the sxmshell config).", file=sys.stderr)
        return 1
    every = max(0.05, a.every)
    end = time.monotonic() + max(0.0, a.seconds)
    rows = []
    out = open(a.csv, "w") if a.csv else None
    if out:
        out.write("seconds,rss_kib,pss_kib\n")
    start = time.monotonic()
    while True:
        try:
            rss, pss = sample(pid)
        except OSError:
            print(f"process {pid} is gone", file=sys.stderr)
            break
        t = time.monotonic() - start
        rows.append((t, rss, pss))
        print(f"{t:7.1f}s  rss {mb(rss):>10}  pss {mb(pss):>10}", flush=True)
        if out:
            out.write(f"{t:.1f},{rss},{pss}\n")
        if time.monotonic() + every > end:
            break
        time.sleep(every)
    if out:
        out.close()
    if not rows:
        return 1
    key = 2 if all(r[2] >= 0 for r in rows) else 1
    vals = [r[key] for r in rows]
    name = "pss" if key == 2 else "rss"
    print(f"{name}: lowest {mb(min(vals))}, average {mb(sum(vals) / len(vals))}, highest {mb(max(vals))} ({len(rows)} samples)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
