#!/bin/sh
# Removes one installed widget folder.
#   widget-remove.sh DEST_DIR ID
# Only a folder named like a widget id directly inside DEST_DIR.
# Exit: 0 removed (or not there), 2 bad id.
dest=$1 id=$2
printf '%s' "$id" | grep -Eq '^[a-z0-9]+(\.[a-z0-9-]+)+$' || { echo "not a widget id: $id" >&2; exit 2; }
[ -n "$dest" ] || exit 2
rm -rf "${dest:?}/$id"
