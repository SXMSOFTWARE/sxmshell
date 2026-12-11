#!/bin/sh
# SxMshell housekeeping that needs root, with fixed steps only, so the
# password box asks for "clean the package cache", not for a shell.
# Run through pkexec (Settings -> System -> Maintenance, with the shell's
# password box). scripts/install.sh copies it to /usr/lib/sxmshell with a
# polkit action that names it; pkexec clears the environment, so the PATH
# override below only matters to the tests.
#
#   sxm-maint orphans   remove packages nothing needs any more
#   sxm-maint cache     keep the last 3 versions of installed packages,
#                       drop the cached versions of removed ones
set -eu
PATH="${SXM_MAINT_PATH:-/usr/bin:/usr/sbin:/bin:/sbin}"
export PATH

case "${1:-}" in
    orphans)
        orphans="$(pacman -Qdtq || true)"
        if [ -z "$orphans" ]; then
            echo "No orphaned packages."
            exit 0
        fi
        # One package name per line; pacman gets them as separate words.
        # shellcheck disable=SC2086
        pacman -Rns --noconfirm $orphans
        ;;
    cache)
        paccache -r
        paccache -ruk0
        ;;
    *)
        echo "usage: sxm-maint orphans|cache" >&2
        exit 2
        ;;
esac
