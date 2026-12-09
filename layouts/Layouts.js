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
    return { def: out, warnings: warnings };
}

function resolve(id, defs) {
    return defs[id] || defs.catisland;
}
