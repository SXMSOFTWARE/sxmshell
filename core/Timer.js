.pragma library

// Timer and Pomodoro arithmetic.

// "10" (minutes), "10m", "90s", "1h30", "1h 30m", "5:00", "1:02:03" -> seconds (0 = not a duration).
function parse(text) {
    const t = String(text || "").trim().toLowerCase();
    if (t === "")
        return 0;
    if (/^\d+$/.test(t))
        return Number(t) * 60;
    if (/^\d+(:\d{1,2}){1,2}$/.test(t)) {
        const p = t.split(":").map(Number);
        if (p.slice(1).some(x => x >= 60))
            return 0;
        return p.length === 2 ? p[0] * 60 + p[1] : p[0] * 3600 + p[1] * 60 + p[2];
    }
    // Numbers with units; a bare number after hours counts as minutes (1h30).
    const re = /(\d+)\s*(saat|sa|h|dakika|dk|min|m|saniye|sec|sn|s)?\s*/gy;
    let total = 0, pos = 0, m;
    while (pos < t.length && (m = re.exec(t)) !== null) {
        const n = Number(m[1]), u = m[2] || "m";
        if (u === "h" || u === "sa" || u === "saat")
            total += n * 3600;
        else if (u === "s" || u === "sec" || u === "sn" || u === "saniye")
            total += n;
        else
            total += n * 60;
        pos = re.lastIndex;
    }
    return pos === t.length ? total : 0;
}

// 75 -> "1:15", 3725 -> "1:02:05".
function format(seconds) {
    const s = Math.max(0, Math.round(seconds));
    const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), r = s % 60;
    const two = n => (n < 10 ? "0" : "") + n;
    return h > 0 ? h + ":" + two(m) + ":" + two(r) : m + ":" + two(r);
}

// Pomodoro: after `work` comes a short break, every `every`-th one a long
// break; after any break comes work. done = finished work rounds so far.
// cfg: { work, shortBreak, longBreak, every } in minutes.
function next(phase, done, cfg) {
    const every = Math.max(1, cfg.every || 4);
    if (phase === "work") {
        const d = done + 1;
        const long = d % every === 0;
        return { phase: long ? "long" : "short", done: d, seconds: (long ? cfg.longBreak : cfg.shortBreak) * 60 };
    }
    return { phase: "work", done: done, seconds: cfg.work * 60 };
}

// 0..1 of the way through.
function progress(left, total) {
    return total > 0 ? Math.max(0, Math.min(1, 1 - left / total)) : 0;
}
