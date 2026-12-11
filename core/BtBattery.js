.pragma library

// Battery of Bluetooth devices (headphones, mice, controllers): the level
// as a whole percent, and when to say that it runs low.

const LOW = 20;
const VERY_LOW = 10;

// 0..100, or -1 when the device doesn't report one.
function percent(device) {
    if (!device || !device.batteryAvailable)
        return -1;
    const b = Number(device.battery);
    if (!Number.isFinite(b))
        return -1;
    return Math.max(0, Math.min(100, Math.round(b * 100)));
}

// 0 fine, 1 low, 2 very low; -1 unknown.
function band(pct) {
    if (pct < 0)
        return -1;
    return pct <= VERY_LOW ? 2 : pct <= LOW ? 1 : 0;
}

// Tell when the level drops into a lower band than the one already told
// for this connection (`told`: 0 none yet). Returns the new band, or 0.
function warn(told, pct) {
    const b = band(pct);
    return b > 0 && b > (told || 0) ? b : 0;
}

// "WH-1000XM5 (80%)", or the name alone.
function withLevel(name, pct) {
    return pct < 0 ? String(name) : String(name) + " (" + pct + "%)";
}

// The lowest level among devices that report one, or -1.
function lowest(devices) {
    let low = -1;
    for (const d of devices || []) {
        const p = percent(d);
        if (p >= 0 && (low < 0 || p < low))
            low = p;
    }
    return low;
}
