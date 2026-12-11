.pragma library

// Synced lyrics: LRC text ("[01:02.34] words") and lrclib.net answers.

// [mm:ss], [mm:ss.xx], [mm:ss:xx], several on one line.
const STAMP = /\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]/g;

function parseLrc(text) {
    const out = [];
    let offset = 0;
    for (const raw of String(text || "").split(/\r?\n/)) {
        const off = /^\[offset:\s*([+-]?\d+)\s*\]/i.exec(raw);
        if (off) {
            offset = Number(off[1]) / 1000;
            continue;
        }
        const times = [];
        let m, last = 0;
        STAMP.lastIndex = 0;
        while ((m = STAMP.exec(raw)) !== null) {
            if (m.index !== last)
                break;
            const frac = m[3] ? Number(m[3]) / Math.pow(10, m[3].length) : 0;
            times.push(Number(m[1]) * 60 + Number(m[2]) + frac);
            last = STAMP.lastIndex;
        }
        if (times.length === 0)
            continue;
        const words = raw.slice(last).trim();
        for (const t of times)
            out.push({ time: Math.max(0, t - offset), text: words });
    }
    out.sort((a, b) => a.time - b.time);
    return out;
}

// The line sung at `position` seconds (-1 before the first one).
function lineAt(lines, position) {
    let lo = 0, hi = (lines || []).length - 1, found = -1;
    while (lo <= hi) {
        const mid = (lo + hi) >> 1;
        if (lines[mid].time <= position) {
            found = mid;
            lo = mid + 1;
        } else {
            hi = mid - 1;
        }
    }
    return found;
}

function lrclibUrl(artist, title, album, duration) {
    const q = ["artist_name=" + encodeURIComponent(artist || ""), "track_name=" + encodeURIComponent(title || "")];
    if (album)
        q.push("album_name=" + encodeURIComponent(album));
    if (duration > 0)
        q.push("duration=" + Math.round(duration));
    return "https://lrclib.net/api/get?" + q.join("&");
}

// { lines, plain, instrumental } from lrclib's JSON ("" or junk = nothing).
function fromLrclib(json) {
    let v;
    try {
        v = JSON.parse(json);
    } catch (e) {
        return { lines: [], plain: "", instrumental: false };
    }
    if (!v || typeof v !== "object")
        return { lines: [], plain: "", instrumental: false };
    return { lines: parseLrc(v.syncedLyrics || ""), plain: String(v.plainLyrics || ""), instrumental: !!v.instrumental };
}

// A file name for the cache: artist - title, safe characters only.
function cacheKey(artist, title) {
    const k = (String(artist || "") + " - " + String(title || "")).toLowerCase().replace(/[^\p{L}\p{N}]+/gu, "_").replace(/^_+|_+$/g, "");
    return k.slice(0, 120) || "unknown";
}

// A local track (xesam:url file:///…/song.flac) -> /…/song.lrc.
function sidecar(url) {
    const u = String(url || "");
    if (!u.startsWith("file://"))
        return "";
    let p;
    try {
        p = decodeURIComponent(u.slice(7));
    } catch (e) {
        return "";
    }
    const dot = p.lastIndexOf(".");
    return (dot > p.lastIndexOf("/") ? p.slice(0, dot) : p) + ".lrc";
}
