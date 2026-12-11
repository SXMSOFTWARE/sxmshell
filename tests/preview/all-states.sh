#!/usr/bin/env bash
# Run the preview for the default state and every tests/preview/states/*.qml.
# Fails if any state prints a QML warning.  Screenshots go to $OUT (default /tmp/sxmshell-states).
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
OUT=${OUT:-/tmp/sxmshell-states}
mkdir -p "$OUT"
run() {
    if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
        xvfb-run -a -s "-screen 0 1920x1080x24" python3 tests/preview/run.py "$@"
    else
        python3 tests/preview/run.py "$@"
    fi
}
fail=0
states=(default)
for f in tests/preview/states/*.qml; do states+=("$(basename "$f" .qml)"); done
for s in "${states[@]}"; do
    arg=()
    [ "$s" != default ] && arg=(--state "$s")
    if run "${arg[@]}" --out "$OUT/$s.png" >"$OUT/$s.log" 2>&1; then
        echo "ok   $s"
    else
        echo "FAIL $s"; grep -E '^\[(warning|error|fatal)\]' "$OUT/$s.log" | head -5
        fail=1
    fi
done
exit $fail
