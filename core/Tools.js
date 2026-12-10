.pragma library

// Screen recording, colour picking and text from the screen (OCR).

function pad(n) {
    return n < 10 ? "0" + n : String(n);
}

function recordFile(d) {
    return "Recording_" + d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) + "_" + pad(d.getHours()) + "-" + pad(d.getMinutes()) + "-" + pad(d.getSeconds()) + ".mp4";
}

function parseColor(out) {
    const m = /^#?([0-9a-fA-F]{6})\b/.exec(String(out || "").trim());
    return m ? "#" + m[1].toUpperCase() : "";
}

function pushColor(list, color) {
    if (!color)
        return (list || []).slice();
    return [color].concat((list || []).filter(c => c !== color)).slice(0, 8);
}

function ocrPreview(text) {
    const t = String(text || "").replace(/\s+/g, " ").trim();
    return { chars: t.length, preview: t.length > 60 ? t.slice(0, 60) + "…" : t };
}

function elapsed(seconds) {
    const h = Math.floor(seconds / 3600), m = Math.floor(seconds % 3600 / 60), s = seconds % 60;
    return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s);
}
