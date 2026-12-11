.pragma library

// Quiet hours: Silent between two times of day, every day. Times are
// "HH:MM" (24 h); a window may run past midnight ("22:00" to "07:00").

// "7:5", "07:05", "7.05" -> minutes after midnight, or -1.
function parse(text) {
    const m = /^\s*(\d{1,2})[:.](\d{1,2})\s*$/.exec(String(text ?? ""));
    if (!m)
        return -1;
    const h = Number(m[1]), min = Number(m[2]);
    if (h > 23 || min > 59)
        return -1;
    return h * 60 + min;
}

function format(minutes) {
    const h = Math.floor(minutes / 60), m = minutes % 60;
    return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m;
}

// Is `now` (minutes after midnight) inside [from, to)? Equal ends mean
// no window at all.
function inside(now, from, to) {
    if (from < 0 || to < 0 || from === to)
        return false;
    return from < to ? now >= from && now < to : now >= from || now < to;
}

// What to do on a tick: "on" when the window starts, "off" when it ends,
// "" otherwise. Only the edges act, so Silent turned off by hand inside
// the window stays off.
function step(wasInside, isInside) {
    if (isInside && !wasInside)
        return "on";
    if (!isInside && wasInside)
        return "off";
    return "";
}
