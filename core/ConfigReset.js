.pragma library

// "Reset this page" in Settings: puts the settings a page shows back to the
// shell's defaults. config/defaults.json is written from config/Config.qml by
// scripts/dev/config-defaults.py:
//   values   the defaults, nested like config.json
//   objects  paths that are JsonObjects in Config.qml (walked into, never
//            assigned, or the binding to the object would be lost)
//   pages    page id -> the leaf settings that page shows ("dock.size", ...)
// Things you made yourself (wallpapers, pins, rules, keybinds, widgets) are
// left out of `pages` by the script, so a reset never throws them away.

function parse(text) {
    try {
        const d = JSON.parse(String(text || ""));
        if (!d || typeof d !== "object" || !d.values || !d.pages)
            return null;
        return d;
    } catch (e) {
        return null;
    }
}

function keysFor(defaults, page) {
    if (!defaults || !defaults.pages)
        return [];
    return defaults.pages[page] || [];
}

function lookup(obj, parts) {
    let o = obj;
    for (const p of parts) {
        // `in` is not reliable on QML objects; a missing property reads undefined.
        if (o === null || o === undefined || typeof o !== "object" || o[p] === undefined)
            return { found: false };
        o = o[p];
    }
    return { found: true, value: o };
}

function clone(v) {
    return v !== null && typeof v === "object" ? JSON.parse(JSON.stringify(v)) : v;
}

function same(a, b) {
    return JSON.stringify(a) === JSON.stringify(b);
}

// The page's settings that differ from the defaults (what a reset would change).
function changed(config, defaults, page) {
    const out = [];
    for (const key of keysFor(defaults, page)) {
        const parts = key.split(".");
        const d = lookup(defaults.values, parts);
        const c = lookup(config, parts);
        if (d.found && c.found && !same(d.value, c.value))
            out.push(key);
    }
    return out;
}

// Assigns the default to every changed setting of the page; returns the keys
// it set. Keys that name an object, or are missing on either side, are skipped.
function apply(config, defaults, page) {
    const objects = (defaults && defaults.objects) || [];
    const set = [];
    for (const key of changed(config, defaults, page)) {
        if (objects.indexOf(key) >= 0)
            continue;
        const parts = key.split(".");
        const leaf = parts.pop();
        const parent = lookup(config, parts);
        const d = lookup(defaults.values, parts.concat([leaf]));
        if (!parent.found || !d.found || parent.value === null || typeof parent.value !== "object")
            continue;
        parent.value[leaf] = clone(d.value);
        set.push(key);
    }
    return set;
}
