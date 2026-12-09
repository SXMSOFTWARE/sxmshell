.pragma library

// Turn other tools' colour files into SxMshell theme seeds
// ({ primary, secondary, tertiary, accent, name? }). Pure functions,
// unit tested; services/ThemeImport.qml runs the tools and applies them.

function hex(v) {
    if (typeof v !== "string")
        return "";
    var m = /^#?([0-9a-fA-F]{6})$/.exec(v.trim());
    return m ? "#" + m[1].toLowerCase() : "";
}

function seeds(primary, secondary, tertiary, accent) {
    if (!primary)
        return null;
    return {
        primary: primary,
        secondary: secondary || primary,
        tertiary: tertiary || secondary || primary,
        accent: accent || primary
    };
}

// `matugen image <wall> --json hex --dry-run`: Material You colours
// generated from the wallpaper, one scheme per mode.
function parseMatugen(text, dark) {
    var j;
    try {
        j = JSON.parse(text);
    } catch (e) {
        return null;
    }
    var c = j && j.colors && j.colors[dark ? "dark" : "light"];
    if (!c)
        return null;
    var pick = function (k) {
        // Older matugen: { primary: "#..." }; newer: { primary: { default: "#..." } }.
        var v = c[k];
        return hex(typeof v === "object" && v ? (v["default"] || v.color) : v);
    };
    return seeds(pick("primary"), pick("secondary"), pick("tertiary"), pick("primary"));
}

// ~/.cache/wal/colors.json from pywal / wallust (pywal format).
function parsePywal(text) {
    var j;
    try {
        j = JSON.parse(text);
    } catch (e) {
        return null;
    }
    var c = j && j.colors;
    if (!c || typeof c !== "object")
        return null;
    return seeds(hex(c.color1), hex(c.color5), hex(c.color6), hex(c.color1));
}

// base16 / tinted-theming YAML scheme. Only the flat `key: value` lines
// matter, so this reads them without a YAML library. Red (base08) leads,
// magenta (base0E) and cyan (base0C) follow.
function parseBase16(text) {
    var v = {};
    var lines = String(text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var m = /^\s*(scheme|name|base0[0-9A-Fa-f])\s*:\s*"?(#[0-9a-fA-F]{6}|[^"#\n]*?)"?\s*(#.*)?$/.exec(lines[i]);
        if (m)
            v[m[1].toLowerCase()] = m[2].trim();
    }
    var red = hex(v.base08);
    if (!red)
        return null;
    var s = seeds(red, hex(v.base0e), hex(v.base0c), red);
    s.name = v.scheme || v.name || "";
    return s;
}

// `swww query`: "<output>: <size>, scale: 1, currently displaying: image: <path>"
function parseSwwwQuery(text) {
    var m = /currently displaying: image: (.+)$/m.exec(String(text || ""));
    return m ? m[1].trim() : "";
}

// `hyprctl hyprpaper listactive`: "<output> = <path>" per line.
function parseHyprpaperActive(text) {
    var m = /^\S+\s*=\s*(\/.+)$/m.exec(String(text || ""));
    return m ? m[1].trim() : "";
}
