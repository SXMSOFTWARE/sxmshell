.pragma library

// systemd-logind, read through gdbus: `loginctl lock-session` (and anything
// else that asks logind to lock, such as hypridle's before_sleep_cmd) sends
// our session a Lock signal; SxMlock answers it.

// `gdbus call ... GetSession <id>` -> "/org/freedesktop/login1/session/_32"
function sessionPath(out) {
    const m = /objectpath '(\/org\/freedesktop\/login1\/session\/[A-Za-z0-9_]+)'/.exec(String(out || ""));
    return m ? m[1] : "";
}

// A line of `gdbus monitor` that is our session's Lock signal.
function isLock(line, path) {
    const s = String(line || "");
    return path !== "" && s.indexOf(path + ": org.freedesktop.login1.Session.Lock ") === 0;
}
