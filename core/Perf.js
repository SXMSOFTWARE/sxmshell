.pragma library

// Settings -> System -> Performance and memory.
//
// The memory profile decides how long a closed window stays built (so it
// opens instantly the next time) and whether the launcher and the control
// center wait ready from the start:
//   fast      everything ready, closed windows kept 5 min
//   balanced  launcher and control center ready, others kept 1 min
//   low       nothing built until it is opened, let go after 10 s

const PROFILES = ["fast", "balanced", "low"];
const KEEP = { fast: 300, balanced: 60, low: 10 };
// Seconds a dropdown offers for "Keep closed windows" (0 = by profile).
const KEEP_CHOICES = [0, 10, 30, 60, 300, 900];

function profile(value) {
    return PROFILES.indexOf(value) >= 0 ? value : "balanced";
}

// Milliseconds a closed lazy window stays built. A hand-set number of
// seconds (1 s .. 1 h) wins over the profile.
function keepMs(prof, seconds) {
    const s = Math.round(Number(seconds));
    if (Number.isFinite(s) && s > 0)
        return Math.min(3600, s) * 1000;
    return KEEP[profile(prof)] * 1000;
}

function keepChoices(current) {
    const list = KEEP_CHOICES.slice();
    const c = Math.round(Number(current));
    if (Number.isFinite(c) && c > 0 && c <= 3600 && list.indexOf(c) < 0)
        list.push(c);
    return list.sort((a, b) => a - b).map(String);
}

// Windows used all the time (launcher, control center) are built at start
// unless memory comes first.
function preload(prof) {
    return profile(prof) !== "low";
}

// Rarely used windows (power menu, editor, switcher ...) wait ready only
// in the fast profile.
function preloadRare(prof) {
    return profile(prof) === "fast";
}

// How much slower periodic sampling runs (system figures, GPU).
function pollScale(saving) {
    return saving ? 2 : 1;
}

// "VmRSS:   123456 kB" lines of /proc/self/status or smaps_rollup -> KiB.
function field(text, name) {
    const m = String(text || "").match(new RegExp("^" + name + ":\\s+(\\d+)\\s*kB", "m"));
    return m ? Number(m[1]) : -1;
}

// 123456 KiB -> "121 MB" (MB as people read it on a desktop: 1024 KiB).
function mb(kib) {
    if (!(kib >= 0))
        return "";
    const v = kib / 1024;
    return (v >= 100 ? Math.round(v) : Math.round(v * 10) / 10) + " MB";
}
