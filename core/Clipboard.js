.pragma library

// Clipboard history on top of cliphist. The shell only reads `cliphist list`
// and hands ids back to `cliphist decode`; cliphist owns the storage.

const BINARY = /^\[\[ binary data (\d+(?:\.\d+)? \S+) (\w+) (\d+)x(\d+) \]\]$/;

// "<id>\t<preview>" lines -> [{ id, line, text, image, format, width, height, size }]
function parseList(out) {
    const rows = [];
    for (const raw of (out || "").split("\n")) {
        const tab = raw.indexOf("\t");
        if (tab < 1)
            continue;
        const id = raw.slice(0, tab);
        if (!/^\d+$/.test(id))
            continue;
        const preview = raw.slice(tab + 1);
        const m = BINARY.exec(preview.trim());
        rows.push({
            id: id,
            line: raw,
            text: m ? "" : preview.replace(/\s+/g, " ").trim(),
            image: !!m,
            format: m ? m[2] : "",
            width: m ? Number(m[3]) : 0,
            height: m ? Number(m[4]) : 0,
            size: m ? m[1] : ""
        });
    }
    return rows;
}

// Every word of the query must appear; "image" matches picture entries.
function filter(list, query) {
    const words = (query || "").toLowerCase().split(/\s+/).filter(w => w.length);
    if (!words.length)
        return list;
    return list.filter(e => {
        const hay = e.image ? ("image " + e.format) : e.text.toLowerCase();
        return words.every(w => hay.indexOf(w) >= 0);
    });
}

function kind(text) {
    const t = (text || "").trim();
    if (/^(https?|ftp):\/\/\S+$/i.test(t))
        return "link";
    if (/^#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i.test(t))
        return "color";
    if (/^~?\/\S*$/.test(t))
        return "path";
    return "text";
}

// Pinned entries: full texts kept by the shell (state.json), not by
// cliphist, so they stay at the top and survive "clear all".
const MAX_PINS = 20;

function preview(text) {
    return (text || "").replace(/\s+/g, " ").trim().slice(0, 200);
}

// [text] -> entries shaped like parseList's, marked pinned.
function pinned(texts) {
    return (texts || []).map((t, i) => ({
        id: "pin" + i,
        line: "",
        text: preview(t),
        full: t,
        image: false,
        pinned: true,
        format: "",
        width: 0,
        height: 0,
        size: ""
    }));
}

// Pins first, then history without the entries a pin already shows.
function merge(pins, entries) {
    const shown = {};
    for (const p of pins)
        shown[p.text] = true;
    return pins.concat((entries || []).filter(e => e.image || !shown[e.text]));
}

// Adds `text` at the top, or takes it away when it is already pinned.
function togglePin(texts, text) {
    const list = (texts || []).slice();
    const i = list.indexOf(text);
    if (i >= 0) {
        list.splice(i, 1);
        return list;
    }
    if (!text || text.trim() === "")
        return list;
    list.unshift(text);
    return list.slice(0, MAX_PINS);
}
