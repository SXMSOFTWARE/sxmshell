#!/usr/bin/env bash
# Quick checks before committing.
#   1. Unit tests for the JS colour engine / helpers (Node) and the
#      terminal cat and the live wallpaper scripts (Python)
#   2. QML smoke test of every preview state against stub Quickshell modules (PySide6)
#   3. Idle check: a settled desktop draws (almost) no frames
set -euo pipefail
cd "$(dirname "$0")/.."
node tests/unit.test.js
python3 tests/cat_test.py
python3 tests/live_test.py
python3 tests/store_test.py
python3 tests/hypr_lua_test.py
python3 tests/install_test.py
python3 tests/gtk_test.py
python3 tests/start_test.py
python3 tests/qs_scan_test.py
python3 tests/sound_check_test.py
tests/preview/all-states.sh
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
    run=(xvfb-run -a -s "-screen 0 1920x1080x24" python3)
else
    run=(python3)
fi
"${run[@]}" tests/preview/run.py --state idle --config tests/preview/configs/quiet.json \
    --idle-frames 20 --out /tmp/sxmshell-idle.png
"${run[@]}" tests/sddm_test.py
