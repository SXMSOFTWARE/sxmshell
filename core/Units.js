.pragma library

// Unit conversion for the launcher: "10 km to mi", "5 kg in lb",
// "100 c f", "1.5 gb mb", "90 min h". Length, weight, temperature, data
// and time; Turkish unit names and "->" work too. Returns null when the
// text is not a conversion.

const UNITS = {
    length: {
        mm: 0.001, cm: 0.01, m: 1, km: 1000, in: 0.0254, inch: 0.0254, ft: 0.3048, feet: 0.3048, foot: 0.3048,
        yd: 0.9144, mi: 1609.344, mile: 1609.344, miles: 1609.344, mil: 1609.344, nm: 1852
    },
    weight: {
        mg: 0.001, g: 1, gr: 1, kg: 1000, t: 1e6, ton: 1e6, oz: 28.349523125, lb: 453.59237, lbs: 453.59237, pound: 453.59237
    },
    data: {
        b: 1, byte: 1, bytes: 1, kb: 1e3, mb: 1e6, gb: 1e9, tb: 1e12, kib: 1024, mib: 1048576, gib: 1073741824, tib: 1099511627776
    },
    time: {
        ms: 0.001, s: 1, sec: 1, sn: 1, saniye: 1, min: 60, dk: 60, dakika: 60, h: 3600, hr: 3600, sa: 3600, saat: 3600,
        d: 86400, day: 86400, days: 86400, gün: 86400, gun: 86400, w: 604800, week: 604800, hafta: 604800
    },
    temperature: { c: "c", "°c": "c", f: "f", "°f": "f", k: "k" }
};

// The symbol shown in the answer.
const SHOW = { inch: "in", feet: "ft", foot: "ft", mile: "mi", miles: "mi", mil: "mi", gr: "g", ton: "t", lbs: "lb", pound: "lb",
    byte: "B", bytes: "B", b: "B", kb: "kB", mb: "MB", gb: "GB", tb: "TB", kib: "KiB", mib: "MiB", gib: "GiB", tib: "TiB",
    sec: "s", sn: "s", saniye: "s", dk: "min", dakika: "min", hr: "h", sa: "h", saat: "h", day: "d", days: "d", gün: "d", gun: "d",
    week: "w", hafta: "w", c: "°C", "°c": "°C", f: "°F", "°f": "°F", k: "K" };

function kindOf(u) {
    for (const k in UNITS)
        if (Object.prototype.hasOwnProperty.call(UNITS[k], u))
            return k;
    return "";
}

function toCelsius(v, u) {
    return u === "c" ? v : u === "f" ? (v - 32) * 5 / 9 : v - 273.15;
}
function fromCelsius(v, u) {
    return u === "c" ? v : u === "f" ? v * 9 / 5 + 32 : v + 273.15;
}

function format(n) {
    if (!isFinite(n))
        return "";
    const a = Math.abs(n);
    if (a !== 0 && (a >= 1e12 || a < 1e-4))
        return n.toExponential(4).replace(/\.?0+e/, "e");
    return String(Number(n.toPrecision(6)));
}

function parse(text) {
    const m = /^\s*(-?\d+(?:[.,]\d+)?)\s*([a-zA-Z°ğüşıöçĞÜŞİÖÇ]+)\s*(?:to|in|->|=|>|için|kaç)?\s+([a-zA-Z°ğüşıöçĞÜŞİÖÇ]+)\s*$/i.exec(String(text || ""));
    if (!m)
        return null;
    const from = m[2].toLowerCase(), to = m[3].toLowerCase();
    const kind = kindOf(from);
    if (kind === "" || kindOf(to) !== kind || from === to)
        return null;
    return { value: Number(m[1].replace(",", ".")), from: from, to: to, kind: kind };
}

function convert(text) {
    const p = parse(text);
    if (!p)
        return null;
    let out;
    if (p.kind === "temperature")
        out = fromCelsius(toCelsius(p.value, UNITS.temperature[p.from]), UNITS.temperature[p.to]);
    else
        out = p.value * UNITS[p.kind][p.from] / UNITS[p.kind][p.to];
    const unit = SHOW[p.to] || p.to;
    const text2 = format(out);
    return { value: out, kind: p.kind, text: text2 + " " + unit, label: format(p.value) + " " + (SHOW[p.from] || p.from) + " = " + text2 + " " + unit };
}
