.pragma library

// The mouse cursor (services/Cursors.qml). "auto" is Bibata Modern: black
// (Classic) on a dark theme, white (Ice) on a light one.

const SIZES = [24, 32, 48];

// `find … -name cursors` output: one theme folder per line.
function parseThemes(text) {
    const names = new Set();
    for (const line of String(text || "").split("\n")) {
        const m = /\/([^/]+)\/cursors\/?$/.exec(line.trim());
        if (m && m[1] !== "default")
            names.add(m[1]);
    }
    return Array.from(names).sort();
}

function pick(choice, dark, available) {
    const have = available || [];
    if (!have.length)
        return "";
    if (choice && choice !== "auto" && have.indexOf(choice) >= 0)
        return choice;
    const order = dark ? ["Bibata-Modern-Classic", "Bibata-Modern-Ice"] : ["Bibata-Modern-Ice", "Bibata-Modern-Classic"];
    for (const n of order.concat(["Adwaita"]))
        if (have.indexOf(n) >= 0)
            return n;
    return have[0];
}

function size(v) {
    const n = Number(v) || 0;
    let best = SIZES[0];
    for (const s of SIZES)
        if (Math.abs(s - n) < Math.abs(best - n))
            best = s;
    return best;
}

function sizes() {
    return SIZES.slice();
}
