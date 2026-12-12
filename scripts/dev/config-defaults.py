#!/usr/bin/env python3
"""Writes config/defaults.json from the defaults in config/Config.qml, for
"Reset this page" in Settings.

    python3 scripts/dev/config-defaults.py          # write it
    python3 scripts/dev/config-defaults.py --check  # exit 1 if out of date

defaults.json holds:
  values   every setting's default, as nested objects
  objects  the paths that are JsonObjects (walked into, never assigned)
  pages    for each Settings page, the settings it shows that a reset may
           put back: read from `Config.a.b` in its QML, without the ones
           that hold your own things (pinned apps, rules, the wallpaper in
           use...), which a reset never throws away.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CONFIG = os.path.join(ROOT, "config", "Config.qml")
PAGES = os.path.join(ROOT, "modules", "settings", "pages")
OUT = os.path.join(ROOT, "config", "defaults.json")

# Your own things, not preferences: a page reset leaves them alone.
KEEP = {
    "theme.wallpaper", "wallpaper.current", "wallpaper.screens", "wallpaper.workspaces",
    "dock.pinned", "launcher.favorites", "windowRules.list", "keybinds.keys", "keybinds.extra",
    "notifications.rules", "notifications.mutedApps", "tools.colors", "tools.profile",
    "calendar.eventFolders", "session.avatar", "session.displayName", "widgets.list",
    "widgets.lock", "widgets.sources", "widgets.allowed", "layout.screens", "firstRun.done",
    "weather.location", "phone.device", "gestures.list",
}
# Settings that only make sense together: when a page shows one of them, a
# reset puts back all of them (the accent alone would leave the other three
# colours of an imported scheme behind).
GROUPS = {"theme.colors"}
# Pages whose settings are lists of your own things, or that reset in
# their own way (Shortcuts has a reset per key).
NO_RESET = {"account", "disks", "displays", "keys", "about", "widgets"}

PROP = re.compile(r"^\s*property\s+(\S+)\s+(\w+)\s*:\s*(.*)$")


def strip_comment(v):
    # A // outside a string ends the value.
    out, quote = [], None
    i = 0
    while i < len(v):
        c = v[i]
        if quote:
            out.append(c)
            if c == "\\" and i + 1 < len(v):
                out.append(v[i + 1])
                i += 1
            elif c == quote:
                quote = None
        elif c in "\"'":
            quote = c
            out.append(c)
        elif v.startswith("//", i):
            break
        else:
            out.append(c)
        i += 1
    return "".join(out).strip()


def literal(text):
    t = text.strip()
    if t.startswith("(") and t.endswith(")"):
        t = t[1:-1].strip()
    return json.loads(t)


def parse_config(src):
    lines = src.split("\n")
    start = next(i for i, l in enumerate(lines) if re.match(r"^\s*JsonAdapter\s*\{", l))
    values, objects = {}, []
    stack = [(values, "")]  # (dict, path prefix)
    depth_open = []  # True for a JsonObject block, False for other braces
    i = start + 1
    while i < len(lines):
        line = strip_comment(lines[i])
        m = PROP.match(line)
        if m:
            typ, name, rest = m.groups()
            cur, prefix = stack[-1]
            path = prefix + name
            if typ == "JsonObject":
                cur[name] = {}
                objects.append(path)
                stack.append((cur[name], path + "."))
                depth_open.append(True)
            else:
                val = rest
                # A value over several lines: up to the matching bracket.
                while val.count("[") + val.count("{") + val.count("(") > val.count("]") + val.count("}") + val.count(")"):
                    i += 1
                    val += " " + strip_comment(lines[i])
                cur[name] = literal(val)
        elif line.endswith("{"):
            depth_open.append(False)
        elif line == "}":
            if not depth_open:
                break  # the JsonAdapter itself
            if depth_open.pop():
                stack.pop()
        i += 1
    return values, objects


def leaf_paths(values, prefix=""):
    out = set()
    for k, v in values.items():
        p = prefix + k
        out.add(p)
        if isinstance(v, dict):
            out |= leaf_paths(v, p + ".")
    return out


def page_keys(values, objects):
    known = leaf_paths(values)
    objs = set(objects)
    pages = {}
    for f in sorted(os.listdir(PAGES)):
        if not f.endswith("Page.qml"):
            continue
        page = f[:-len("Page.qml")]
        page = page[0].lower() + page[1:]
        if page in NO_RESET:
            continue
        with open(os.path.join(PAGES, f), encoding="utf-8") as fh:
            src = fh.read()
        keys = set()
        for m in re.finditer(r"\bConfig((?:\.[a-zA-Z_]\w*)+)", src):
            parts = m.group(1).lstrip(".").split(".")
            # The longest path that is a setting and not a JsonObject.
            for n in range(len(parts), 0, -1):
                p = ".".join(parts[:n])
                if p in known and p not in objs:
                    keys.add(p)
                    break
        for g in GROUPS:
            if any(k.startswith(g + ".") for k in keys):
                keys |= {p for p in known if p.startswith(g + ".") and p not in objs}
        keys = sorted(k for k in keys if k not in KEEP and not any(k.startswith(x + ".") for x in KEEP))
        if keys:
            pages[page] = keys
    return pages


def build():
    with open(CONFIG, encoding="utf-8") as fh:
        values, objects = parse_config(fh.read())
    return {"values": values, "objects": objects, "pages": page_keys(values, objects)}


def main():
    text = json.dumps(build(), indent=2, ensure_ascii=False) + "\n"
    if "--check" in sys.argv:
        try:
            with open(OUT, encoding="utf-8") as fh:
                same = fh.read() == text
        except FileNotFoundError:
            same = False
        if not same:
            print("config/defaults.json is out of date: python3 scripts/dev/config-defaults.py", file=sys.stderr)
            return 1
        return 0
    with open(OUT, "w", encoding="utf-8") as fh:
        fh.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
