.pragma library

// scripts/sxmshell-doctor.sh --plain prints one line per check:
// "ok|warn|fail<TAB>check<TAB>detail". Settings -> About shows them.

const LEVELS = { ok: 0, warn: 1, fail: 2 };

function parse(text) {
    const out = [];
    for (const raw of String(text || "").split("\n")) {
        const p = raw.split("\t");
        if (p.length < 2 || !(p[0] in LEVELS))
            continue;
        out.push({ level: p[0], check: p[1], detail: p.slice(2).join("\t") });
    }
    return out;
}

// 0 all good, 1 warnings, 2 something needed is missing.
function worst(checks) {
    return (checks || []).reduce((w, c) => Math.max(w, LEVELS[c.level] || 0), 0);
}

// Problems first (fail, then warn), then the rest in the order given.
function sorted(checks) {
    return (checks || []).map((c, i) => ({ c: c, i: i })).sort((a, b) => (LEVELS[b.c.level] - LEVELS[a.c.level]) || (a.i - b.i)).map(x => x.c);
}

// A failed module's file name, for a short line: "modules/bar/BarModule.qml"
// from a full file URL.
function moduleName(source) {
    const s = String(source || "");
    const i = s.lastIndexOf("/modules/");
    return i >= 0 ? s.slice(i + 1) : s.replace(/^file:\/\//, "");
}

// The first line of a QML error, without the file URL in front.
function firstError(text) {
    const line = String(text || "").split("\n").map(l => l.trim()).find(l => l !== "") || "";
    return line.replace(/^(?:qrc|file):\/\/\S*?:\d+(?::\d+)?:?\s*/, "");
}
