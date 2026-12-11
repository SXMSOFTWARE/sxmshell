#!/bin/sh
# The shell's own updates from its git checkout (services/SelfUpdate.qml).
#   self-update.sh check   fetch, then: branch, head, behind, ahead, dirty, log lines
#   self-update.sh apply   fast-forward only; prints "updated OLD..NEW"
# Never merges, rebases or throws local changes away.
dir=$(cd "$(dirname "$0")/.." && pwd -P)
# Nobody is at a terminal: never ask for a password or a host key, and run
# no hooks from the checkout (a pulled post-merge hook would run as us).
GIT_TERMINAL_PROMPT=0
GIT_ASKPASS=true
SSH_ASKPASS=true
GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh} -o BatchMode=yes"
export GIT_TERMINAL_PROMPT GIT_ASKPASS SSH_ASKPASS GIT_SSH_COMMAND
git() { command git -c core.hooksPath=/dev/null -c core.fsmonitor=false "$@"; }
git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "error not a git checkout"; exit 0; }
upstream() { git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null; }
# A branch switched to from FETCH_HEAD has no upstream: follow the branch of
# the same name on origin when there is one (scripts/install.sh does too).
if ! up=$(upstream); then
    branch=$(git -C "$dir" symbolic-ref --quiet --short HEAD) || { echo "error no upstream branch"; exit 0; }
    if ! git -C "$dir" fetch --quiet origin "+refs/heads/$branch:refs/remotes/origin/$branch" 2>/dev/null ||
        ! git -C "$dir" branch --quiet --set-upstream-to="origin/$branch" "$branch" >/dev/null 2>&1 ||
        ! up=$(upstream); then
        echo "error no upstream branch"
        exit 0
    fi
fi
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
        # A command the update added (~/.local/bin) is linked too.
        [ -f "$dir/scripts/install.sh" ] && bash "$dir/scripts/install.sh" --links --yes >/dev/null 2>&1
        echo "updated $old..$(git -C "$dir" rev-parse --short HEAD)"
        ;;
    *) echo "error unknown command"; exit 2 ;;
esac
