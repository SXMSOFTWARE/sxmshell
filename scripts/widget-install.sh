#!/bin/sh
# Installs third-party widgets from a git repository.
#   widget-install.sh [--update] URL DEST_DIR
# URL: https://..., file:///..., or owner/repo (GitHub). The repository is
# either one widget (manifest.json at the top) or a collection (one folder
# per widget). Each widget is copied to DEST_DIR/<id> without git data and
# with the URL in .sxm-source. Nothing from the repository is run: no hooks,
# no submodules, and the shell asks before a widget's code is used.
# Prints "#installed <id> <dir>" or "#error <message>" per widget.
# Exit: 0 something installed, 2 bad arguments or URL, 3 download failed,
#       4 no widget found, 5 every widget refused.
update=0
if [ "$1" = "--update" ]; then
    update=1
    shift
fi
url=$1 dest=$2
fail() {
    echo "#error $2"
    exit "$1"
}
[ -n "$url" ] && [ -n "$dest" ] || fail 2 "usage: widget-install.sh [--update] URL DEST_DIR"
case $url in
https://*/* | file:///*) ;;
-*) fail 2 "not a repository address: $url" ;;
*://* | *::*) fail 2 "only https:// and file:// addresses are allowed" ;;
*/*)
    printf '%s' "$url" | grep -Eq '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' || fail 2 "not a repository address: $url"
    url="https://github.com/$url"
    ;;
*) fail 2 "not a repository address: $url" ;;
esac

tmp=$(mktemp -d) || fail 3 "could not make a temporary folder"
trap 'rm -rf "$tmp"' EXIT INT TERM
GIT_TERMINAL_PROMPT=0 git -c protocol.allow=never -c protocol.https.allow=always -c protocol.file.allow=always \
    -c core.hooksPath=/dev/null clone --quiet --depth 1 --no-recurse-submodules -- "$url" "$tmp/repo" >/dev/null 2>"$tmp/err" ||
    fail 3 "could not download $url: $(tail -n 1 "$tmp/err")"

if [ -f "$tmp/repo/manifest.json" ]; then
    set -- "$tmp/repo"
else
    set --
    for m in "$tmp"/repo/*/manifest.json; do
        [ -f "$m" ] && set -- "$@" "${m%/manifest.json}"
    done
fi
[ $# -gt 0 ] || fail 4 "no widget (manifest.json) found"

mkdir -p "$dest" || fail 2 "cannot write to $dest"
installed=0
for src in "$@"; do
    id=$(tr '\n' ' ' <"$src/manifest.json" | sed -n 's/.*"id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
    if ! printf '%s' "$id" | grep -Eq '^[a-z0-9]+(\.[a-z0-9-]+)+$'; then
        echo "#error ${id:-(no id)}: not a valid widget id"
        continue
    fi
    case $id in org.sxmshell.*)
        echo "#error $id: built-in names are reserved"
        continue
        ;;
    esac
    # A link could point anywhere on this computer (~/.ssh, say) and change
    # what the widget is without changing its files.
    if [ -n "$(find "$src" -type l -print -quit)" ]; then
        echo "#error $id: has symbolic links, which widgets may not have"
        continue
    fi
    if [ -e "$dest/$id" ] && [ "$update" = 0 ]; then
        echo "#error $id: already installed"
        continue
    fi
    stage="$dest/.incoming-$id"
    rm -rf "$stage"
    cp -R "$src" "$stage" && rm -rf "$stage/.git" && printf '%s\n' "$url" >"$stage/.sxm-source" || {
        rm -rf "$stage"
        echo "#error $id: could not copy"
        continue
    }
    rm -rf "${dest:?}/$id" && mv "$stage" "$dest/$id" || {
        rm -rf "$stage"
        echo "#error $id: could not install"
        continue
    }
    echo "#installed $id $dest/$id"
    installed=$((installed + 1))
done
[ "$installed" -gt 0 ] || exit 5
exit 0
