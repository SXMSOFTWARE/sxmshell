.pragma library

// Daily copies of config.json, kept in ~/.config/sxmshell/backups as
// config-YYYYMMDD-HHMMSS.json (the newest few), so a change you regret, a
// profile that changed too much or a bad hand edit can be undone from
// Settings -> About. Restoring one copies the current settings first.

const PATTERN = /^config-(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})(\d{2})\.json$/;

function pad(n) {
    return (n < 10 ? "0" : "") + n;
}

// config-20261212-093005.json
function name(date) {
    const d = date || new Date();
    return "config-" + d.getFullYear() + pad(d.getMonth() + 1) + pad(d.getDate()) + "-" + pad(d.getHours()) + pad(d.getMinutes()) + pad(d.getSeconds()) + ".json";
}

// `ls -1` of the folder -> [{ name, date, day }], newest first. Other files
// are left out.
function parse(listing) {
    const out = [];
    for (const raw of String(listing || "").split("\n")) {
        const n = raw.trim();
        const m = PATTERN.exec(n);
        if (!m)
            continue;
        const d = new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +m[6]);
        if (isNaN(d.getTime()))
            continue;
        out.push({ name: n, date: d, day: m[1] + m[2] + m[3] });
    }
    out.sort((a, b) => b.date - a.date);
    return out;
}

// True when no copy was made on `now`'s day.
function needsDaily(list, now) {
    const day = name(now).slice(7, 15);
    return !(list || []).some(b => b.day === day);
}

// The names past the newest `keep`.
function toPrune(list, keep) {
    return (list || []).slice(Math.max(0, keep)).map(b => b.name);
}

// "Today 09:30", "Yesterday 21:05" or "10.12.2026 18:00". `t` translates.
function label(b, now, t) {
    const tr = t || (s => s);
    const n = now || new Date();
    const hm = pad(b.date.getHours()) + ":" + pad(b.date.getMinutes());
    const day = d => d.getFullYear() * 10000 + d.getMonth() * 100 + d.getDate();
    const y = new Date(n.getFullYear(), n.getMonth(), n.getDate() - 1);
    if (day(b.date) === day(n))
        return tr("Today %1").replace("%1", hm);
    if (day(b.date) === day(y))
        return tr("Yesterday %1").replace("%1", hm);
    return pad(b.date.getDate()) + "." + pad(b.date.getMonth() + 1) + "." + b.date.getFullYear() + " " + hm;
}

// sh -c SCRIPT sh config dir name keep: copies a usable config.json into
// dir/name, keeps the newest `keep` copies and prints the folder.
const BACKUP_SCRIPT = "mkdir -p \"$2\" || exit 1\n" +
    "[ -s \"$1\" ] || exit 2\n" +
    "cp -f \"$1\" \"$2/$3\" || exit 1\n" +
    "ls -1 \"$2\" | grep -E '^config-[0-9]{8}-[0-9]{6}[.]json$' | sort -r | tail -n +$(($4 + 1)) | while read -r f; do rm -f \"$2/$f\"; done\n" +
    "ls -1 \"$2\"";

function backupCommand(config, dir, backupName, keep) {
    return ["sh", "-c", BACKUP_SCRIPT, "sh", config, dir, backupName, String(keep)];
}

function listCommand(dir) {
    return ["sh", "-c", "ls -1 \"$1\" 2>/dev/null; true", "sh", dir];
}

// The settings as they were when the Settings window opened, for "Undo
// changes" there. Not a daily copy: never listed or pruned.
function sessionName() {
    return "session-open.json";
}

function sessionCommand(config, dir) {
    return ["sh", "-c", "mkdir -p \"$2\" && [ -s \"$1\" ] && cp -f \"$1\" \"$2/$3\"", "sh", config, dir, sessionName()];
}

// Prints "changed" once config.json differs from the copy made on opening.
function changedCommand(config, dir) {
    return ["sh", "-c", "cmp -s \"$1\" \"$2/$3\" && echo same || echo changed", "sh", config, dir, sessionName()];
}

// A name from the list, never a path: restoring reads only from the folder.
function safeName(n) {
    return PATTERN.test(String(n || ""));
}
