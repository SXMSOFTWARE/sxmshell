#!/bin/sh
# The shell's own updates from its git checkout (services/ShellUpdate.qml).
#   self-update.sh check   fetch, then: remote, official, signed, branch, head,
#                          behind, ahead, dirty, log lines
#   self-update.sh apply   fast-forward only; prints "updated OLD..NEW"
#   self-update.sh where   remote, official, signers (nothing fetched)
# Never merges, rebases or throws local changes away.
#
# Safety (SECURITY.md):
#   - Updates come only over https or ssh (or from a folder on this computer);
#     an http:// or git:// address could be changed on the way, so it is refused.
#   - "official 1" only for the project's own GitHub repository. The shell
#     installs by itself only from there; from any other address it asks.
#   - With ~/.config/sxmshell/allowed_signers (git's SSH "allowed signers"
#     format), every new commit must be signed by one of those keys, or the
#     update is not installed. The file lives outside the checkout, so an
#     update cannot change whom it trusts.
dir=$(cd "$(dirname "$0")/.." && pwd -P)
signers=${SXM_ALLOWED_SIGNERS:-${XDG_CONFIG_HOME:-$HOME/.config}/sxmshell/allowed_signers}
# Nobody is at a terminal: never ask for a password or a host key, and run
# no hooks from the checkout (a pulled post-merge hook would run as us).
GIT_TERMINAL_PROMPT=0
GIT_ASKPASS=true
SSH_ASKPASS=true
GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh} -o BatchMode=yes"
export GIT_TERMINAL_PROMPT GIT_ASKPASS SSH_ASKPASS GIT_SSH_COMMAND
# Only https, ssh and local folders; every fetched object is checked.
git() {
    command git -c core.hooksPath=/dev/null -c core.fsmonitor=false \
        -c protocol.allow=never -c protocol.https.allow=always -c protocol.ssh.allow=always -c protocol.file.allow=always \
        -c transfer.fsckObjects=true -c gpg.ssh.allowedSignersFile="$signers" "$@"
}
git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "error not a git checkout"; exit 0; }
branch=$(git -C "$dir" symbolic-ref --quiet --short HEAD) || { echo "error no upstream branch"; exit 0; }

# The address of the remote the branch follows (origin when it follows none).
remote=$(git -C "$dir" config "branch.$branch.remote" 2>/dev/null) || remote=origin
url=$(git -C "$dir" remote get-url "$remote" 2>/dev/null) || { echo "error no upstream branch"; exit 0; }
# What is shown: the address without a user name or token in it.
shown=$(printf '%s' "$url" | sed -E 's#^([a-zA-Z][a-zA-Z0-9+.-]*://)[^/@]*@#\1#')
case $url in
    https://* | ssh://* | file://* | /*) ;;
    *://*) echo "error the update address is not encrypted; use https://github.com/SXMSOFTWARE/sxmshell"; exit 0 ;;
    [!/]*:*) ;; # scp-like ssh: git@github.com:owner/repo
    *) ;;       # a relative folder
esac
official=0
if printf '%s' "$shown" | grep -Eiq '^(https://github\.com/|ssh://git@github\.com/|git@github\.com:)SXMSOFTWARE/sxmshell(\.git)?/?$'; then
    official=1
fi

trusting() { [ -s "$signers" ] && grep -q '^[^#[:space:]]' "$signers"; }
# Where updates come from, without going online.
if [ "$1" = where ]; then
    echo "remote $shown"
    echo "official $official"
    if trusting; then echo "signers 1"; else echo "signers 0"; fi
    exit 0
fi

upstream() { git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null; }
# A branch switched to from FETCH_HEAD has no upstream: follow the branch of
# the same name on origin when there is one (scripts/install.sh does too).
if ! up=$(upstream); then
    if ! git -C "$dir" fetch --quiet origin "+refs/heads/$branch:refs/remotes/origin/$branch" 2>/dev/null ||
        ! git -C "$dir" branch --quiet --set-upstream-to="origin/$branch" "$branch" >/dev/null 2>&1 ||
        ! up=$(upstream); then
        echo "error no upstream branch"
        exit 0
    fi
fi

# signed: off (no allowed_signers file), all, some or none of HEAD..upstream.
signed() {
    trusting || { echo off; return; }
    marks=$(git -C "$dir" log --format='%G?' "HEAD..$up" 2>/dev/null) || { echo none; return; }
    [ -n "$marks" ] || { echo all; return; }
    good=$(printf '%s\n' "$marks" | grep -c '^G$')
    total=$(printf '%s\n' "$marks" | grep -c .)
    if [ "$good" = "$total" ]; then echo all; elif [ "$good" -gt 0 ]; then echo some; else echo none; fi
}

case $1 in
    check)
        # The followed branch itself: a single-branch clone's refspec may not cover it.
        merge=$(git -C "$dir" config "branch.$branch.merge" 2>/dev/null)
        case $merge in
            refs/heads/*) git -C "$dir" fetch --quiet "$remote" "+$merge:refs/remotes/$remote/${merge#refs/heads/}" 2>/dev/null ;;
            *) git -C "$dir" fetch --quiet "$remote" 2>/dev/null ;;
        esac || { echo "error could not reach the remote"; exit 0; }
        echo "remote $shown"
        echo "official $official"
        echo "signed $(signed)"
        echo "branch $branch"
        echo "head $(git -C "$dir" rev-parse HEAD)"
        echo "behind $(git -C "$dir" rev-list --count "HEAD..$up")"
        echo "ahead $(git -C "$dir" rev-list --count "$up..HEAD")"
        if [ -n "$(git -C "$dir" status --porcelain --untracked-files=no)" ]; then echo "dirty 1"; else echo "dirty 0"; fi
        git -C "$dir" log --format='log %s' --no-merges -n 20 "HEAD..$up"
        ;;
    apply)
        # Checked again here: the check's answer is not trusted.
        s=$(signed)
        case $s in some | none) echo "error an update commit is not signed by a trusted key"; exit 0 ;; esac
        old=$(git -C "$dir" rev-parse --short HEAD)
        git -C "$dir" merge --ff-only --quiet "$up" 2>/dev/null || { echo "error the update could not be applied without merging"; exit 0; }
        # A command the update added (~/.local/bin) is linked too.
        [ -f "$dir/scripts/install.sh" ] && bash "$dir/scripts/install.sh" --links --yes >/dev/null 2>&1
        echo "updated $old..$(git -C "$dir" rev-parse --short HEAD)"
        ;;
    *) echo "error unknown command"; exit 2 ;;
esac
