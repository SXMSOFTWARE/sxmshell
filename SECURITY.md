# Security

SxMshell runs as you, with your files, your clipboard and your network. This
page says how to report a problem, what the shell does to keep strangers'
code off your computer, and what to set up yourself.

## Reporting a problem

Please do **not** open a public issue for a security problem. Use
**Security → Report a vulnerability** on the repository's GitHub page (a
private report only the maintainers see). Say what an attacker could do and
how to reproduce it.

Fixes go to the newest version only.

## What the shell does

### Its own updates

`scripts/self-update.sh` (Settings → About → Shell updates):

- Updates come only over **https** or **ssh**, or from a folder on this
  computer. An `http://` or `git://` address is refused: anyone on the way
  could change what arrives.
- Only a clean **fast-forward**: no merge, no rebase, your own changes are
  never thrown away. Hooks in the checkout never run, and every fetched
  object is checked (`transfer.fsckObjects`).
- **Install by itself** works only for the project's own repository
  (`github.com/SXMSOFTWARE/sxmshell`). From any other address (a fork, a
  mirror, an address changed in `.git/config`) the update waits for your
  click, and Settings shows the address.
- **Signed updates (optional, recommended).** Put the maintainers' public
  SSH keys in `~/.config/sxmshell/allowed_signers` (git's
  ["allowed signers" format](https://git-scm.com/docs/git-config#Documentation/git-config.txt-gpgsshallowedSignersFile)):

  ```
  maintainer@example.com namespaces="git" ssh-ed25519 AAAA...
  ```

  From then on an update is installed only when **every** new commit is
  signed by one of those keys; otherwise Settings says so, a notification
  warns you, and nothing changes. The file is outside the checkout, so an
  update cannot change whom you trust. Delete the file to turn it off.

### Widgets from other people

`scripts/widget-install.sh` and `scripts/widget-catalog.sh`:

- A widget's code (QML) can do anything you can. It **never runs until you
  approve it** in Settings → Widgets. The approval is for that id, that
  version, those permissions and a **checksum of its files**: a new
  version, a new permission or any changed file asks again.
- Installing runs nothing from the repository (no hooks, no submodules),
  only `https://` and `file://` addresses are taken, built-in names are
  reserved, and a widget with symbolic links is refused.
- Only approve widgets from people you trust, and read the code first.

### The bug report

`scripts/sxm-report.py` (Settings → About → Bug report) hides passwords,
keys and tokens (also in shapes like `ghp_…`, `AKIA…`, `sk-…`, JSON web
tokens, private key blocks and `https://user:password@host`), e-mail, IP
and MAC addresses, Wi-Fi names, and your user and computer names. The file
is readable only by you. Nothing is uploaded: you decide where it goes.
Read it before you send it anyway.

### Notifications

Pictures in a notification's text are never loaded (a remote picture tells
the sender that you saw it, and from which address).

### Root

The shell never asks for your password itself. The one thing it runs as
root is `/usr/lib/sxmshell/sxm-maint` through `pkexec` (two fixed steps:
remove orphaned packages, clean the package cache), and polkit asks for the
administrator password every time.

### The repository

- CI runs with a read-only token. GitHub Actions are pinned to commits, and
  Dependabot proposes their updates. Only the release job may write, and it
  only makes a *draft*.
- `scripts/lint.sh` (and so CI) fails when a tracked file holds something
  shaped like a key or a password (`scripts/dev/secret-scan.py`;
  `--history` checks every commit).

## For maintainers

Settings on GitHub that only an owner can turn on:

- Two-factor sign-in on every account that can push.
- A ruleset for `main` (and release tags): pull request required, CI must
  pass, no force-push, no deletion.
- Signed commits (an SSH signing key added to GitHub), so that users can
  turn on signed updates.
- Secret scanning with push protection, Dependabot alerts and security
  updates, and private vulnerability reporting (Settings → Code security).
- Actions → General: "Read repository contents" as the default token
  permission, and no approving of pull requests by Actions.
