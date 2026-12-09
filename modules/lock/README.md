# SxMlock (planned)

Lock screen built on Quickshell's `WlSessionLock` (ext-session-lock-v1) with
authentication through PAM (`Quickshell.Services.Pam`). SxMshell never stores
or verifies passwords itself.

Until it lands, the control center's lock button runs
`config.json -> session.lockCommand` (default `loginctl lock-session`), which
works with hypridle + hyprlock.
