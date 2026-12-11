.pragma library

// config.json as read from disk: usable, or broken (a typo while editing it
// by hand, a half-written file). A broken file is never written over: it is
// kept as config.json.broken-<time>, and the last good copy (config.json.bak)
// or the settings in use come back instead.

// "ok" for a JSON object, "empty" for a blank file, "broken" otherwise.
function check(text) {
    const t = String(text === undefined || text === null ? "" : text).trim();
    if (t === "")
        return "empty";
    try {
        const v = JSON.parse(t);
        return v !== null && typeof v === "object" && !Array.isArray(v) ? "ok" : "broken";
    } catch (e) {
        return "broken";
    }
}

// The name the broken file is kept under: config.json.broken-20261211-153000.
function brokenName(path, date) {
    const d = date || new Date();
    const p = n => (n < 10 ? "0" : "") + n;
    return path + ".broken-" + d.getFullYear() + p(d.getMonth() + 1) + p(d.getDate()) + "-" + p(d.getHours()) + p(d.getMinutes()) + p(d.getSeconds());
}

// sh -c SCRIPT sh config broken-name try-backup: keeps the broken file, then
// puts the last good copy back when there is one and it may be tried.
// Prints "restored" or "defaults".
const RECOVER_SCRIPT = "f=$1; cp -f \"$f\" \"$2\" || exit 1\n" +
    "if [ \"$3\" = 1 ] && [ -s \"$f.bak\" ]; then cp -f \"$f.bak\" \"$f\" && echo restored && exit 0; fi\n" +
    "echo defaults";

function recoverCommand(path, brokenPath, tryBackup) {
    return ["sh", "-c", RECOVER_SCRIPT, "sh", path, brokenPath, tryBackup ? "1" : "0"];
}

// A good file is copied to config.json.bak (only when it changed).
function backupCommand(path) {
    return ["sh", "-c", "cmp -s \"$1\" \"$1.bak\" || cp -f \"$1\" \"$1.bak\"", "sh", path];
}
