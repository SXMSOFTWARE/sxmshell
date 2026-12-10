.pragma library

// cava for the visualizer widget: raw ascii output, one line per frame,
// levels 0-100 split by ';'.

function clamp(v, lo, hi) {
    v = Math.round(Number(v) || 0);
    return Math.max(lo, Math.min(hi, v));
}

function config(bars, framerate) {
    return [
        "[general]",
        "bars = " + clamp(bars, 4, 128),
        "framerate = " + clamp(framerate, 10, 60),
        "[input]",
        "method = pipewire",
        "source = auto",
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

// Whether the bar's visualizer shows (and holds cava): bar.visualizer
// "always", or while something plays ("playing", and "off" when a layout
// lists the section itself).
function barVisible(mode, playing) {
    return mode === "always" || !!playing;
}
