#!/bin/sh
# Lists widget manifests for services/Widgets.qml:
#   widget-catalog.sh BUILTIN_DIR USER_DIR
# Each widget: "#dir <folder> builtin|user", then its manifest.json.
# Only reads files; nothing in a widget folder is run.
list() {
    for d in "$1"/*/; do
        [ -f "${d}manifest.json" ] || continue
        printf '#dir %s %s\n' "${d%/}" "$2"
        cat "${d}manifest.json"
        echo
    done
}
list "$1" builtin
[ -d "$2" ] && list "$2" user
exit 0
