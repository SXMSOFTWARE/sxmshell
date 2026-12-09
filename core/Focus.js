.pragma library

// Focus sessions: a fixed length, notifications held back until it ends.

function remaining(endsAt, now) {
    return Math.max(0, Math.ceil((endsAt - now) / 1000));
}

function pad(n) {
    return n < 10 ? "0" + n : String(n);
}

function format(seconds) {
    const h = Math.floor(seconds / 3600), m = Math.floor(seconds % 3600 / 60), s = seconds % 60;
    return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s);
}

function clampMinutes(m) {
    const n = Math.round(Number(m));
    if (!isFinite(n))
        return 25;
    return Math.min(240, Math.max(5, n));
}
