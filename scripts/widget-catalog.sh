#!/bin/sh
# Lists widget manifests for services/Widgets.qml:
#   widget-catalog.sh BUILTIN_DIR USER_DIR
# Each widget: "#dir <folder> builtin|user", for a user widget "#hash <sha256>"
# of its files (so changed code asks for approval again, even with the same
# version), then its manifest.json. Lines of a manifest that start with "#"
# are dropped: JSON never needs one, and a manifest must not be able to add
# a "#dir ... builtin" line of its own. Only reads files; nothing in a widget
# folder is run.
nl='
'

# One checksum over every file's path and contents, and every link's target.
fingerprint() {
    (
        cd "$1" || exit 1
        {
            find . -type f ! -name .sxm-source -print0 | LC_ALL=C sort -z | xargs -0r sha256sum --
            find . -type l -printf 'link %p -> %l\n' | LC_ALL=C sort
        } | sha256sum | cut -d' ' -f1
    )
}

list() {
    for d in "$1"/*/; do
        [ -f "${d}manifest.json" ] || continue
        # A folder name with a line break could start a line of its own.
        case $d in *"$nl"*) continue ;; esac
        printf '#dir %s %s\n' "${d%/}" "$2"
        if [ "$2" = user ]; then
            h=$(fingerprint "$d") && printf '#hash %s\n' "$h"
        fi
        sed '/^[[:space:]]*#/d' "${d}manifest.json"
        echo
    done
}
list "$1" builtin
[ -d "$2" ] && list "$2" user
exit 0
