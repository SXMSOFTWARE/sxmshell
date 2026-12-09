.pragma library

// SxMshell colour engine.
//
// Pure JavaScript (no Qt dependency) so it can be unit-tested with Node:
//   node tests/colors.test.js
//
// It turns a small set of seed colours (a "preset") into a full set of
// Material Design 3 inspired colour roles for dark and light mode.
// Every component in the shell reads these roles through Theme.colors,
// never hard-coded values.

function clamp(x, lo, hi) {
    return Math.max(lo, Math.min(hi, x));
}

function parseHex(hex) {
    var s = String(hex || "").trim().replace(/^#/, "");
    if (s.length === 3)
        s = s[0] + s[0] + s[1] + s[1] + s[2] + s[2];
    if (s.length === 8) // #AARRGGBB (Qt style) -> drop alpha
        s = s.substring(2);
    if (!/^[0-9a-fA-F]{6}$/.test(s))
        return null;
    return {
        r: parseInt(s.substring(0, 2), 16) / 255,
        g: parseInt(s.substring(2, 4), 16) / 255,
        b: parseInt(s.substring(4, 6), 16) / 255
    };
}

function isColor(hex) {
    return parseHex(hex) !== null;
}

function toHex(rgb, alpha) {
    function h(v) {
        var n = Math.round(clamp(v, 0, 1) * 255).toString(16);
        return n.length === 1 ? "0" + n : n;
    }
    var out = "#";
    if (alpha !== undefined && alpha < 1)
        out += h(alpha);
    return out + h(rgb.r) + h(rgb.g) + h(rgb.b);
}

function rgbToHsl(rgb) {
    var r = rgb.r, g = rgb.g, b = rgb.b;
    var max = Math.max(r, g, b), min = Math.min(r, g, b);
    var l = (max + min) / 2;
    var h = 0, s = 0;
    if (max !== min) {
        var d = max - min;
        s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
        if (max === r)
            h = (g - b) / d + (g < b ? 6 : 0);
        else if (max === g)
            h = (b - r) / d + 2;
        else
            h = (r - g) / d + 4;
        h /= 6;
    }
    return { h: h, s: s, l: l };
}

function hslToRgb(hsl) {
    var h = hsl.h, s = hsl.s, l = hsl.l;
    if (s === 0)
        return { r: l, g: l, b: l };
    function hue2rgb(p, q, t) {
        if (t < 0) t += 1;
        if (t > 1) t -= 1;
        if (t < 1 / 6) return p + (q - p) * 6 * t;
        if (t < 1 / 2) return q;
        if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
        return p;
    }
    var q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    var p = 2 * l - q;
    return {
        r: hue2rgb(p, q, h + 1 / 3),
        g: hue2rgb(p, q, h),
        b: hue2rgb(p, q, h - 1 / 3)
    };
}

function hsl(hex) {
    var rgb = parseHex(hex);
    return rgb ? rgbToHsl(rgb) : { h: 0, s: 0, l: 0.5 };
}

// Same hue as `hex`, at the given lightness. `satScale` lets surfaces be
// calmer than accents; `satMax` caps neon-looking results.
function tone(hex, lightness, satScale, satMax) {
    var c = hsl(hex);
    var s = c.s * (satScale === undefined ? 1 : satScale);
    if (satMax !== undefined)
        s = Math.min(s, satMax);
    return toHex(hslToRgb({ h: c.h, s: clamp(s, 0, 1), l: clamp(lightness, 0, 1) }));
}

// Lighten (positive) or darken (negative) by an absolute lightness delta.
function shift(hex, delta) {
    var c = hsl(hex);
    return toHex(hslToRgb({ h: c.h, s: c.s, l: clamp(c.l + delta, 0, 1) }));
}

function mix(a, b, t) {
    var x = parseHex(a), y = parseHex(b);
    if (!x || !y)
        return a;
    return toHex({
        r: x.r + (y.r - x.r) * t,
        g: x.g + (y.g - x.g) * t,
        b: x.b + (y.b - x.b) * t
    });
}

function withAlpha(hex, alpha) {
    var rgb = parseHex(hex);
    return rgb ? toHex(rgb, clamp(alpha, 0, 1)) : hex;
}

// WCAG relative luminance and contrast ratio, used by tests and to pick
// readable "on" colours.
function luminance(hex) {
    var rgb = parseHex(hex);
    if (!rgb)
        return 0;
    function lin(v) {
        return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    }
    return 0.2126 * lin(rgb.r) + 0.7152 * lin(rgb.g) + 0.0722 * lin(rgb.b);
}

function contrast(a, b) {
    var la = luminance(a), lb = luminance(b);
    var hi = Math.max(la, lb), lo = Math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
}

// Pick the more readable of two candidate foreground colours.
function readableOn(bg, light, dark) {
    return contrast(bg, light) >= contrast(bg, dark) ? light : dark;
}

// Move `fg` lighter (dir = +1) or darker (dir = -1), keeping its hue, until it
// reaches `min` contrast against `bg` (or lightness runs out).
function ensureContrast(fg, bg, min, dir) {
    var c = hsl(fg);
    var out = fg;
    for (var i = 0; i < 60 && contrast(out, bg) < min; i++) {
        c.l = clamp(c.l + dir * 0.01, 0, 1);
        out = toHex(hslToRgb(c));
    }
    return out;
}

// Accent role group: base / on / container / onContainer.
function accentRoles(seed, dark) {
    if (dark) {
        var base = tone(seed, 0.66, 1, 0.85);
        var container = tone(seed, 0.28, 0.9, 0.75);
        var on = readableOn(base, tone(seed, 0.97, 0.3), tone(seed, 0.14, 0.9));
        on = ensureContrast(on, base, 4.6, luminance(on) > luminance(base) ? 1 : -1);
        return {
            base: base,
            on: on,
            container: container,
            onContainer: ensureContrast(tone(seed, 0.90, 0.8), container, 4.6, 1)
        };
    }
    // Light mode: darken until white text is comfortably readable on it
    // (bright hues such as green or amber need a lot more than blue).
    var lbase = ensureContrast(tone(seed, 0.40, 1, 0.9), "#ffffff", 4.6, -1);
    var lcontainer = tone(seed, 0.89, 0.9, 0.9);
    return {
        base: lbase,
        on: readableOn(lbase, "#ffffff", tone(seed, 0.10, 0.9)),
        container: lcontainer,
        onContainer: ensureContrast(tone(seed, 0.14, 0.9), lcontainer, 4.6, -1)
    };
}

// Build the complete role set.
//   preset:    { primary, secondary, tertiary, neutral, accent? }
//   overrides: same keys plus background / surface; empty strings ignored.
//   dark:      bool
//   tint:      0..1, how much of the preset's hue the neutral surfaces and
//              text keep. 0.08 (default) reads as graphite; 1 = fully tinted.
function generate(preset, overrides, dark, tint) {
    var k = typeof tint === "number" && isFinite(tint) ? clamp(tint, 0, 1) : 0.08;
    overrides = overrides || {};
    function pick(key, fallback) {
        var v = overrides[key];
        return isColor(v) ? v : (isColor(preset[key]) ? preset[key] : fallback);
    }

    var primarySeed = pick("primary", "#dc143c");
    var secondarySeed = pick("secondary", primarySeed);
    var tertiarySeed = pick("tertiary", secondarySeed);
    var neutralSeed = isColor(preset.neutral) ? preset.neutral : primarySeed;
    var accentSeed = isColor(overrides.accent) ? overrides.accent : (isColor(preset.accent) ? preset.accent : primarySeed);
    var errorSeed = "#e5484d";

    var p = accentRoles(primarySeed, dark);
    var s = accentRoles(secondarySeed, dark);
    var t = accentRoles(tertiarySeed, dark);
    var e = accentRoles(errorSeed, dark);

    var r = {
        primary: p.base, onPrimary: p.on, primaryContainer: p.container, onPrimaryContainer: p.onContainer,
        secondary: s.base, onSecondary: s.on, secondaryContainer: s.container, onSecondaryContainer: s.onContainer,
        tertiary: t.base, onTertiary: t.on, tertiaryContainer: t.container, onTertiaryContainer: t.onContainer,
        error: e.base, onError: e.on, errorContainer: e.container, onErrorContainer: e.onContainer
    };

    // Accent: the most vibrant colour, used sparingly (active workspace,
    // focus rings, sliders). Kept more saturated than primary.
    r.accent = dark ? tone(accentSeed, 0.58, 1.1, 0.95) : tone(accentSeed, 0.45, 1.1, 0.95);
    r.onAccent = readableOn(r.accent, "#ffffff", "#140005");

    // Neutral surfaces stay grey: the preset shows in the accent, not in the
    // chrome. `k` (theme.surfaceTint) lets the hue back in.
    var ns = (dark ? 0.55 : 0.35) * k;
    var nmax = (dark ? 0.42 : 0.35) * k;
    var surface;
    if (isColor(overrides.surface))
        surface = overrides.surface;
    else
        surface = dark ? tone(neutralSeed, 0.085, ns, nmax) : tone(neutralSeed, 0.975, ns, nmax);

    var background = isColor(overrides.background) ? overrides.background : (dark ? shift(surface, -0.025) : shift(surface, 0.01));

    var step = dark ? 1 : -1;
    r.background = background;
    r.surface = surface;
    r.surfaceDim = shift(surface, -0.03);
    r.surfaceBright = shift(surface, step * 0.13);
    r.surfaceContainerLowest = shift(surface, -step * 0.03);
    r.surfaceContainerLow = shift(surface, step * 0.025);
    r.surfaceContainer = shift(surface, step * 0.05);
    r.surfaceContainerHigh = shift(surface, step * 0.08);
    r.surfaceContainerHighest = shift(surface, step * 0.115);

    r.onBackground = dark ? tone(neutralSeed, 0.93, 0.3 * k, 0.25 * k) : tone(neutralSeed, 0.10, 0.4 * k, 0.35 * k);
    r.onSurface = r.onBackground;
    r.onSurfaceVariant = dark ? tone(neutralSeed, 0.70, 0.35 * k, 0.3 * k) : tone(neutralSeed, 0.32, 0.35 * k, 0.3 * k);
    r.outline = dark ? tone(neutralSeed, 0.54, 0.35 * k, 0.3 * k) : tone(neutralSeed, 0.46, 0.3 * k, 0.25 * k);
    r.outlineVariant = dark ? tone(neutralSeed, 0.20, 0.45 * k, 0.35 * k) : tone(neutralSeed, 0.86, 0.35 * k, 0.3 * k);

    r.shadow = "#000000";
    r.scrim = "#000000";
    r.success = dark ? "#5fd38d" : "#1e8e4e";
    r.warning = dark ? "#f5b94a" : "#a86a00";
    r.inverseSurface = dark ? tone(neutralSeed, 0.90, 0.3 * k) : tone(neutralSeed, 0.18, 0.4 * k);
    r.inverseOnSurface = dark ? tone(neutralSeed, 0.15, 0.4 * k) : tone(neutralSeed, 0.94, 0.3 * k);
    return r;
}
