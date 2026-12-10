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

// ---------------------------------------------------------------- theme files
// One file to share a look: { sxmshellTheme: 1, name, theme: {...} }.
// Only the look travels; this machine's wallpaper, where the colours came
// from and whether Hyprland's blur is changed stay out.

var THEME_FORMAT = 1;
var COLOR_KEYS = ["primary", "secondary", "tertiary", "accent", "background", "surface"];
// key: [kind, a, b] - num: range; enum: choices; font: a font family name.
var THEME_KEYS = {
    preset: ["id"],
    mode: ["enum", ["dark", "light"]],
    radius: ["num", 0, 40],
    surfaceTint: ["num", 0, 1],
    transparency: ["num", 0, 1],
    material: ["enum", ["solid", "glass"]],
    blur: ["bool"],
    blurSize: ["num", 0, 40],
    blurPasses: ["num", 0, 8],
    shadow: ["num", 0, 1],
    animationSpeed: ["num", 0, 4],
    fontFamily: ["font"],
    monoFamily: ["font"],
    iconFamily: ["font"]
};

function checkValue(spec, v) {
    switch (spec[0]) {
    case "num":
        return typeof v === "number" && isFinite(v) && v >= spec[1] && v <= spec[2];
    case "enum":
        return spec[1].indexOf(v) >= 0;
    case "bool":
        return typeof v === "boolean";
    case "id":
        return typeof v === "string" && /^[a-z][a-z0-9-]{0,31}$/.test(v);
    case "font":
        return typeof v === "string" && /^[A-Za-z0-9 ._-]{1,64}$/.test(v);
    }
    return false;
}

function exportTheme(cfg, name) {
    var theme = {};
    for (var k in THEME_KEYS)
        if (cfg[k] !== undefined && checkValue(THEME_KEYS[k], cfg[k]))
            theme[k] = cfg[k];
    theme.colors = {};
    var c = cfg.colors || {};
    for (var i = 0; i < COLOR_KEYS.length; i++)
        theme.colors[COLOR_KEYS[i]] = hex(c[COLOR_KEYS[i]]);
    return JSON.stringify({ sxmshellTheme: THEME_FORMAT, name: String(name || "").trim() || "Theme", theme: theme }, null, 2);
}

// Returns { name, theme, errors }: only the values that check out.
function parseThemeFile(text) {
    var f;
    try {
        f = JSON.parse(String(text).replace(/^﻿/, ""));
    } catch (e) {
        return { name: "", theme: {}, errors: ["not a JSON file"] };
    }
    if (!f || typeof f !== "object" || typeof f.sxmshellTheme !== "number" || !f.theme || typeof f.theme !== "object")
        return { name: "", theme: {}, errors: ["not an SxMshell theme file"] };
    if (f.sxmshellTheme > THEME_FORMAT)
        return { name: "", theme: {}, errors: ["made by a newer SxMshell (format " + f.sxmshellTheme + ")"] };
    var theme = {}, errors = [];
    for (var k in f.theme) {
        var v = f.theme[k];
        if (k === "colors") {
            theme.colors = {};
            for (var ck in (v || {})) {
                if (COLOR_KEYS.indexOf(ck) < 0)
                    continue;
                var h = v[ck] === "" ? "" : hex(v[ck]);
                if (h === "" && v[ck] !== "")
                    errors.push("colors." + ck + ": not a #rrggbb colour");
                else
                    theme.colors[ck] = h;
            }
        } else if (THEME_KEYS[k]) {
            if (checkValue(THEME_KEYS[k], v))
                theme[k] = v;
            else
                errors.push(k + ": " + JSON.stringify(v) + " is not allowed");
        }
    }
    return { name: typeof f.name === "string" ? f.name.slice(0, 64) : "", theme: theme, errors: errors };
}

function themeFileName(name) {
    var s = String(name || "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "");
    return (s || "theme") + ".json";
}
