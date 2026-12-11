#!/bin/sh
# The shell's own updates from its git checkout (services/SelfUpdate.qml).
#   self-update.sh check   fetch, then: branch, head, behind, ahead, dirty, log lines
#   self-update.sh apply   fast-forward only; prints "updated OLD..NEW"
# Never merges, rebases or throws local changes away.
dir=$(cd "$(dirname "$0")/.." && pwd -P)
git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "error not a git checkout"; exit 0; }
up=$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || { echo "error no upstream branch"; exit 0; }
case $1 in
    check)
        git -C "$dir" fetch --quiet 2>/dev/null || { echo "error could not reach the remote"; exit 0; }
        echo "branch $(git -C "$dir" rev-parse --abbrev-ref HEAD)"
        echo "head $(git -C "$dir" rev-parse HEAD)"
        echo "behind $(git -C "$dir" rev-list --count "HEAD..$up")"
        echo "ahead $(git -C "$dir" rev-list --count "$up..HEAD")"
        if [ -n "$(git -C "$dir" status --porcelain --untracked-files=no)" ]; then echo "dirty 1"; else echo "dirty 0"; fi
        git -C "$dir" log --format='log %s' --no-merges -n 20 "HEAD..$up"
        ;;
    apply)
        old=$(git -C "$dir" rev-parse --short HEAD)
        git -C "$dir" merge --ff-only --quiet "$up" 2>/dev/null || { echo "error the update could not be applied without merging"; exit 0; }
        echo "updated $old..$(git -C "$dir" rev-parse --short HEAD)"
        ;;
    *) echo "error unknown command"; exit 2 ;;
esac
