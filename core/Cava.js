.pragma library

// cava for the visualizer widget: raw ascii output, one line per frame,
// levels 0-100 split by ';'.

function clamp(v, lo, hi) {
    v = Math.round(Number(v) || 0);
    return Math.max(lo, Math.min(hi, v));
}

// Where cava listens. "pulse" with the default output's monitor names the
// exact device (works through pipewire-pulse); "pipewire" with source auto
// leaves the choice to the session manager, which on some setups links cava
// to a microphone or to nothing, so the bars never move.
function input(method, sinkName) {
    const name = String(sinkName || "").replace(/[^\w.:@+-]/g, "");
    if (method === "pulse")
        return { method: "pulse", source: name ? name + ".monitor" : "auto" };
    return { method: "pipewire", source: "auto" };
}

// The input to try after `current` stopped working.
function nextInput(current) {
    return current === "pulse" ? "pipewire" : "pulse";
}

function config(bars, framerate, inp) {
    const i = inp || input("pipewire", "");
    return [
        "[general]",
        "bars = " + clamp(bars, 4, 128),
        "framerate = " + clamp(framerate, 10, 60),
        "[input]",
        "method = " + (i.method === "pulse" ? "pulse" : "pipewire"),
        "source = " + (String(i.source || "auto").replace(/[^\w.:@+-]/g, "") || "auto"),
        "[output]",
        "method = raw",
        "raw_target = /dev/stdout",
        "data_format = ascii",
        "ascii_max_range = 100",
        "bar_delimiter = 59",
        "frame_delimiter = 10",
        "[smoothing]",
        "noise_reduction = 77",
        ""
    ].join("\n");
}

function parseFrame(line, bars) {
    const parts = String(line).split(";");
    const out = [];
    for (let i = 0; i < bars; i++) {
        const v = Number(parts[i]);
        out.push(isFinite(v) && parts[i] !== "" && parts[i] !== undefined ? Math.max(0, Math.min(1, v / 100)) : 0);
    }
    return out;
}

function silent(levels) {
    return levels.every(v => v < 0.02);
}

// n bars from however many cava gives: averages when shrinking, repeats
// when growing.
function resample(levels, n) {
    const out = [];
    const m = levels.length;
    for (let i = 0; i < n; i++) {
        if (m === 0) {
            out.push(0);
            continue;
        }
        const a = Math.floor(i * m / n), b = Math.max(a + 1, Math.floor((i + 1) * m / n));
        let sum = 0;
        for (let j = a; j < b; j++)
            sum += levels[j];
        out.push(sum / (b - a));
    }
    return out;
}

// Where each of `n` bars goes across `width`: [{ x, w }] on whole pixels,
// so the edges stay sharp at any size (a Row with fractional widths blurs
// them). `gap` is the share of a bar's width left between bars; bars wider
// than `maxW` stay at maxW and the rest of the room goes into the gaps.
function barLayout(width, n, gap, maxW) {
    const out = [];
    if (!(width > 0) || !(n > 0))
        return out;
    let s = Math.max(1, Math.round(width / n * (gap ?? 0.3)));
    let w = (width - s * (n - 1)) / n;
    const cap = maxW > 0 ? maxW : Infinity;
    if (w > cap) {
        w = cap;
        s = n > 1 ? (width - w * n) / (n - 1) : 0;
    }
    if (w < 1) {
        w = 1;
        s = n > 1 ? Math.max(0, (width - n) / (n - 1)) : 0;
    }
    for (let i = 0; i < n; i++) {
        const x = Math.round(i * (w + s));
        const r = Math.round(i * (w + s) + w);
        out.push({ x: x, w: Math.max(1, r - x) });
    }
    return out;
}

// How many bars fit `width` at about `pitch` px each (bar + gap), within
// [lo, hi]: the visualizer widget keeps its bars the same size when you
// resize it, adding bars instead of stretching them.
function fitCount(width, lo, hi, pitch) {
    const n = Math.round((width > 0 ? width : 0) / (pitch > 0 ? pitch : 13));
    return Math.max(lo, Math.min(hi, n));
}

// Whether the bar's visualizer shows (and holds cava): bar.visualizer
// "always", or while something plays ("playing", and "off" when a layout
// lists the section itself).
function barVisible(mode, playing) {
    return mode === "always" || !!playing;
}
