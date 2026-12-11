#!/usr/bin/env python3
"""Top processes for the control center's process page.

  sxm-top.py [--interval SECONDS] [--count N]
      Prints one JSON line per interval: {"cpu": [...], "mem": [...]}, the
      top N processes by CPU and by resident memory. Each entry:
      {"pid", "start", "name", "cpu", "rss", "own"}. cpu is the share of
      the whole machine (0..1) since the last line; start is the process's
      start time in clock ticks, so a pid that was reused can be told
      apart. Runs until stdin closes or it is killed. Reads /proc only.

  sxm-top.py kill PID START [--force]
      Ends one process: SIGTERM, or SIGKILL with --force. Only when PID
      still has that START and belongs to this user.
      Exit codes: 0 sent, 2 gone (or the pid now names another process),
      3 not this user's, 1 other error.
"""

import json
import os
import signal
import sys
import time

PAGE = os.sysconf("SC_PAGE_SIZE") if hasattr(os, "sysconf") else 4096


# ------------------------------------------------------------ parsing

def parse_stat(text):
    """/proc/PID/stat -> (comm, ppid, utime+stime, starttime).

    comm sits in parentheses and may hold spaces or ')', so split at the
    last ')'."""
    left = text.index("(")
    right = text.rindex(")")
    comm = text[left + 1:right]
    rest = text[right + 2:].split()
    # rest[0] is field 3 (state); field N is rest[N - 3].
    ppid = int(rest[1])
    ticks = int(rest[11]) + int(rest[12])
    start = int(rest[19])
    return comm, ppid, ticks, start


def total_ticks(text):
    """First line of /proc/stat -> all CPU ticks summed."""
    for line in text.splitlines():
        if line.startswith("cpu "):
            return sum(int(x) for x in line.split()[1:])
    return 0


def display_name(comm, cmdline):
    """A readable name: comm is cut at 15 characters, so prefer the
    program's file name from the command line when it starts the same way."""
    if cmdline:
        first = cmdline.split("\0")[0]
        base = os.path.basename(first)
        if base and len(comm) >= 15 and base.startswith(comm):
            return base
    return comm


def top(entries, key, count):
    return sorted(entries, key=lambda e: (-e[key], e["pid"]))[:count]


# ------------------------------------------------------------ reading

def read(path):
    with open(path, "rb") as f:
        return f.read().decode("utf-8", "replace")


def snapshot(proc="/proc"):
    """pid -> dict for every user-space process."""
    out = {}
    for d in os.listdir(proc):
        if not d.isdigit():
            continue
        base = os.path.join(proc, d)
        try:
            comm, ppid, ticks, start = parse_stat(read(base + "/stat"))
            if ppid == 2 or int(d) == 2:
                continue  # kernel threads
            statm = read(base + "/statm").split()
            rss = int(statm[1]) * PAGE
            uid = os.stat(base).st_uid
            cmdline = read(base + "/cmdline")
        except (OSError, ValueError, IndexError):
            continue  # gone meanwhile, or not readable
        out[int(d)] = {
            "pid": int(d), "start": start, "ticks": ticks, "rss": rss,
            "uid": uid, "name": display_name(comm, cmdline),
        }
    return out


def frame(prev, cur, prev_total, cur_total, me, count):
    span = max(1, cur_total - prev_total)
    entries = []
    for pid, p in cur.items():
        old = prev.get(pid)
        used = p["ticks"] - old["ticks"] if old and old["start"] == p["start"] else 0
        entries.append({
            "pid": pid, "start": p["start"], "name": p["name"],
            "cpu": round(max(0, used) / span, 4), "rss": p["rss"],
            "own": p["uid"] == me,
        })
    return {"cpu": top(entries, "cpu", count), "mem": top(entries, "rss", count)}


def watch(interval, count, proc="/proc"):
    me = os.getuid()
    prev, prev_total = snapshot(proc), total_ticks(read(proc + "/stat"))
    while True:
        time.sleep(interval)
        cur, cur_total = snapshot(proc), total_ticks(read(proc + "/stat"))
        print(json.dumps(frame(prev, cur, prev_total, cur_total, me, count)), flush=True)
        prev, prev_total = cur, cur_total


# ------------------------------------------------------------ ending

def end(pid, start, force=False, proc="/proc", sender=os.kill):
    try:
        _, _, _, now = parse_stat(read("%s/%d/stat" % (proc, pid)))
        uid = os.stat("%s/%d" % (proc, pid)).st_uid
    except (OSError, ValueError, IndexError):
        return 2
    if now != start:
        return 2
    if uid != os.getuid():
        return 3
    try:
        sender(pid, signal.SIGKILL if force else signal.SIGTERM)
    except ProcessLookupError:
        return 2
    except PermissionError:
        return 3
    return 0


def main(argv):
    if argv[:1] == ["kill"]:
        try:
            pid, start = int(argv[1]), int(argv[2])
        except (IndexError, ValueError):
            print("usage: sxm-top.py kill PID START [--force]", file=sys.stderr)
            return 1
        return end(pid, start, "--force" in argv[3:])
    interval, count = 2.0, 8
    args = list(argv)
    while args:
        a = args.pop(0)
        if a == "--interval":
            interval = max(0.2, float(args.pop(0)))
        elif a == "--count":
            count = max(1, int(args.pop(0)))
        else:
            print("unknown argument: " + a, file=sys.stderr)
            return 1
    try:
        watch(interval, count)
    except (KeyboardInterrupt, BrokenPipeError):
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
