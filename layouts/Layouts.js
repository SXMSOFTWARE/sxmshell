.pragma library

// Layout definitions (layouts/*.json) and user overrides
// (config.json -> layout.overrides). Pure functions, unit tested.

function isObject(v) {
    return v !== null && typeof v === "object" && !Array.isArray(v);
}

function clone(v) {
    return JSON.parse(JSON.stringify(v));
}

// Deep-merge `overrides` over `def`: objects merge, arrays and scalars
// replace. Where the layout has an object (bar, shells, shells.dock...)
// and the override is not one, the layout's value is kept and a warning
// is pushed onto `warnings` (optional). Neither input is modified.
function merge(def, overrides, warnings) {
    const out = clone(def);
    if (!isObject(overrides))
        return out;
    (function into(dst, src, path) {
        for (const k in src) {
            const v = src[k];
            if (isObject(dst[k]) && !isObject(v)) {
                if (warnings)
                    warnings.push(path + k + " must be an object, got " + JSON.stringify(v) + "; keeping the layout's");
            } else if (isObject(v) && isObject(dst[k]))
                into(dst[k], v, path + k + ".");
            else
                dst[k] = clone(v);
        }
    })(out, overrides, "");
    return out;
}

// Keep the definition usable whatever the user wrote: bar sections must be
// arrays of known section ids.
function validate(def, knownSections) {
    const out = clone(def);
    const warnings = [];
    if (!isObject(out.bar))
        out.bar = {};
    for (const side of ["left", "center", "right"]) {
        const list = out.bar[side];
        if (list === undefined) {
            out.bar[side] = [];
            continue;
        }
        if (!Array.isArray(list)) {
            warnings.push("bar." + side + " must be a list, got " + JSON.stringify(list));
            out.bar[side] = [];
            continue;
        }
        out.bar[side] = list.filter(id => {
            const ok = knownSections.indexOf(id) >= 0;
            if (!ok)
                warnings.push("unknown bar section '" + id + "' in bar." + side);
            return ok;
        });
    }
    // Optional section lists the dock shows beside its apps.
    const dock = out.shells && out.shells.dock;
    if (isObject(dock)) {
        for (const side of ["leading", "trailing"]) {
            const list = dock[side];
            if (list === undefined)
                continue;
            if (!Array.isArray(list)) {
                warnings.push("shells.dock." + side + " must be a list, got " + JSON.stringify(list));
                dock[side] = [];
                continue;
            }
            dock[side] = list.filter(id => {
                const ok = knownSections.indexOf(id) >= 0;
                if (!ok)
                    warnings.push("unknown section '" + id + "' in shells.dock." + side);
                return ok;
            });
        }
    }
    return { def: out, warnings: warnings };
}

// Which screen edge popups (control center, calendar) open from: the top
// bar's edge, or the dock's when there is no top bar.
function panelEdge(def, barPosition, dockPosition) {
    const shells = (def && def.shells) || {};
    const bar = shells.topbar ? shells.topbar.enabled !== false : true;
    if (bar)
        return barPosition === "bottom" ? "bottom" : "top";
    return dockPosition === "bottom" ? "bottom" : "top";
}

function resolve(id, defs) {
    return defs[id] || defs.catisland;
}

// The Cat Island shows on top bars only: a layout with an island and a top
// bar, the bar switched on and placed at the top.
//   s = { island, topbar, barEnabled, barPosition, dock, dockPosition, dockThickness }
function islandShown(s) {
    return !!(s.island && s.topbar && s.barEnabled && s.barPosition === "top");
}

// Where volume / brightness levels show when the island cannot: null while
// it can, otherwise bottom centre, lifted over a bottom dock.
function osdPlacement(s) {
    if (islandShown(s))
        return null;
    const lift = s.dock && s.dockPosition === "bottom" ? s.dockThickness : 0;
    return { edge: "bottom", margin: 48 + lift };
}

// config.json -> layout.screens: { "HDMI-A-1": "minimal" }. A screen not
// listed, or listed with a layout that does not exist, uses the main one.
function screenLayoutId(screens, name, mainId, known) {
    const id = screens && typeof screens === "object" ? screens[name] : undefined;
    return typeof id === "string" && known.indexOf(id) >= 0 ? id : mainId;
}

// bar.visualizer ("off" | "playing" | "always"): when on and the layout
// does not place the visualizer itself, put it right after the media
// section, or else at the start of the right side.
function withVisualizer(bar, mode) {
    if (mode !== "playing" && mode !== "always")
        return bar;
    const sides = ["left", "center", "right"];
    if (sides.some(s => Array.isArray(bar[s]) && bar[s].indexOf("visualizer") >= 0))
        return bar;
    const out = clone(bar);
    for (const s of sides) {
        const i = Array.isArray(out[s]) ? out[s].indexOf("media") : -1;
        if (i >= 0) {
            out[s].splice(i + 1, 0, "visualizer");
            return out;
        }
    }
    out.right = ["visualizer"].concat(Array.isArray(out.right) ? out.right : []);
    return out;
}
