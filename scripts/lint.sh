#!/usr/bin/env bash
# Checks before committing; CI runs the same steps.
#   1. shellcheck on every shell script, and no keys or passwords in the
#      tracked files (scripts/dev/secret-scan.py)
#   2. Unit tests: the JS colour engine / helpers (Node) and every
#      tests/*_test.py (the installer, the terminal cat, the live wallpaper,
#      the widget store, record/OCR tools, the Hyprland Lua module, ...)
#   3. QML smoke test of every preview state against stub Quickshell modules (PySide6)
#   4. Idle check: a settled desktop draws (almost) no frames
#
#   scripts/lint.sh           all of it
#   scripts/lint.sh --quick   1 and 2 only (no PySide6 needed)
#
# A missing shellcheck or Lua is a warning here and an error in CI
# (SXM_STRICT=1, which CI sets). SXM_QMLLINT=1 also runs qmllint, which needs
# Quickshell installed to resolve the shell's imports.
set -euo pipefail
cd "$(dirname "$0")/.."

QUICK=0
for arg in "$@"; do
    case "$arg" in
        --quick) QUICK=1 ;;
        -h | --help) sed -n '2,16p' "$0"; exit 0 ;;
        *) echo "unknown option: $arg" >&2; exit 2 ;;
    esac
done
STRICT="${SXM_STRICT:-0}"
step() { printf '\n\033[1m== %s\033[0m\n' "$*"; }
missing() {
    if [ "$STRICT" = 1 ]; then
        echo "lint: $1 is missing (SXM_STRICT=1)" >&2
        exit 1
    fi
    echo "lint: $1 not found, skipped" >&2
}

step shellcheck
if command -v shellcheck >/dev/null; then
    git ls-files -z '*.sh' | xargs -0 shellcheck -S warning
else
    missing shellcheck
fi

if [ "${SXM_QMLLINT:-0}" = 1 ]; then
    step qmllint
    qmllint=$(command -v qmllint6 || command -v qmllint || true)
    [ -n "$qmllint" ] || { echo "lint: qmllint not found" >&2; exit 1; }
    git ls-files -z '*.qml' ':!tests/' | xargs -0 "$qmllint"
fi

step "secrets"
python3 scripts/dev/secret-scan.py

step "unit tests (Node)"
node tests/unit.test.js

step "script tests (Python)"
# The Lua module test needs an interpreter; in strict mode it must not skip.
if [ "$STRICT" = 1 ]; then export SXM_REQUIRE_LUA=1; fi
for t in tests/*_test.py; do
    case "$t" in tests/sddm_test.py) continue ;; esac   # needs PySide6: below
    echo "-- $t"
    python3 "$t"
done

[ "$QUICK" = 1 ] && exit 0

step "QML smoke test"
tests/preview/all-states.sh
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
    run=(xvfb-run -a -s "-screen 0 1920x1080x24" python3)
else
    run=(python3)
fi
step "idle check"
"${run[@]}" tests/preview/run.py --state idle --config tests/preview/configs/quiet.json \
    --idle-frames 20 --out "${TMPDIR:-/tmp}/sxmshell-idle.png"
step "SDDM theme"
"${run[@]}" tests/sddm_test.py
