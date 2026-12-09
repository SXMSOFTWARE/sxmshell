#!/usr/bin/env bash
# Quick checks before committing.
#   1. Unit tests for the JS colour engine / helpers (Node)
#   2. QML smoke test + screenshot against stub Quickshell modules (PySide6)
set -euo pipefail
cd "$(dirname "$0")/.."
node tests/unit.test.js
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
    xvfb-run -a -s "-screen 0 1920x1080x24" python3 tests/preview/run.py --out /tmp/sxmshell-preview.png
else
    python3 tests/preview/run.py --out /tmp/sxmshell-preview.png
fi
