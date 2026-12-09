.pragma library

// Wallpaper picker helpers.

// The next (delta 1) or previous (-1) picture; the first one if the
// current wallpaper is not in the list.
function step(list, current, delta) {
    if (!list.length)
        return "";
    const i = list.indexOf(current);
    if (i < 0)
        return list[0];
    return list[(i + delta + list.length) % list.length];
}

// A picture other than the current one; r is a number in [0, 1).
function randomOther(list, current, r) {
    const others = list.filter(p => p !== current);
    if (!others.length)
        return list.length ? list[0] : "";
    return others[Math.min(others.length - 1, Math.floor(r * others.length))];
}

function clamp01(v) {
    return Math.max(0, Math.min(1, v));
}

// swww --transition-pos takes fractions with the origin at the bottom left.
function transitionPos(x, y, width, height) {
    if (!(width > 0) || !(height > 0))
        return "0.500,0.500";
    return clamp01(x / width).toFixed(3) + "," + clamp01(1 - y / height).toFixed(3);
}
