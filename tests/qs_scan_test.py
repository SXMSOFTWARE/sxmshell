"""Quickshell only gives a folder a QML module (qmldir) when its scanner
reaches that folder: it starts at shell.qml's folder and follows the
`import qs.x.y` and `import "dir"` lines in the header of each file it scans.
Files loaded by URL (Loader { source: ... }) are not followed, so a folder
that is only ever loaded that way gets no module, and every `import qs.…`
and same-folder type inside it fails on a real desktop ("module qs.components
is not installed", "Bar is not a type"). The preview harness doesn't use the
scanner, so this test mirrors it (src/core/scan.cpp) and checks that every
folder with QML types is reached.
Run: python3 tests/qs_scan_test.py"""

import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP = {"tests", "docs", ".git", "assets", "scripts", "i18n", "node_modules"}


def header_imports(path):
    """Import targets from a file header, as Quickshell's scanner reads them."""
    out = []
    with open(path, encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if line.startswith("import"):
                i = line.find(" qs.")
                if i != -1:
                    m = re.match(r"[A-Za-z0-9_.]+", line[i + 4:])
                    out.append(os.path.join(ROOT, *m.group(0).split(".")))
                    continue
                q = re.search(r'"([^"]+)"', line)
                if q:
                    out.append(os.path.normpath(os.path.join(os.path.dirname(path), q.group(1))))
            elif line.startswith("pragma") or line.startswith("//"):
                continue
            elif "{" in line:
                break
    return out


def scan():
    scanned = set()

    def scan_dir(d):
        if d in scanned:
            return
        scanned.add(d)
        for name in sorted(os.listdir(d)):
            p = os.path.join(d, name)
            if os.path.isfile(p) and name[0].isupper() and name.endswith(".qml"):
                for imp in header_imports(p):
                    if os.path.isdir(imp):
                        scan_dir(imp)

    scan_dir(ROOT)
    return scanned


def qml_dirs():
    found = set()
    for d, subdirs, files in os.walk(ROOT):
        rel = os.path.relpath(d, ROOT)
        if rel.split(os.sep)[0] in SKIP:
            subdirs[:] = []
            continue
        if any(f[0].isupper() and f.endswith(".qml") for f in files):
            found.add(d)
    return found


class Scanner(unittest.TestCase):
    def test_every_qml_folder_is_reached_from_shell_qml(self):
        missing = sorted(os.path.relpath(d, ROOT) for d in qml_dirs() - scan())
        self.assertEqual(missing, [], "Quickshell would give these folders no module")

    def test_mirror_follows_imports(self):
        # Sanity check of the mirror itself: config is imported from Main's tree.
        self.assertIn(os.path.join(ROOT, "config"), scan())


if __name__ == "__main__":
    unittest.main()
