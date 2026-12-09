// Unit tests for the pure-JS parts of SxMshell (no Qt needed).
//   node tests/unit.test.js
"use strict";
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

function load(file) {
    const ctx = {};
    vm.createContext(ctx);
    const src = fs.readFileSync(path.join(__dirname, "..", file), "utf8").replace(".pragma library", "");
    vm.runInContext(src, ctx);
    return ctx;
}

const C = load("themes/ColorUtils.js");
const P = load("themes/Presets.js");
const U = load("core/Utils.js");

let passed = 0;
function test(name, fn) {
    try {
        fn();
        passed++;
    } catch (e) {
        console.error("FAIL", name, "\n ", e.message);
        process.exitCode = 1;
    }
}

// --- colour engine ---------------------------------------------------------
test("hex round trip", () => {
    assert.strictEqual(C.toHex(C.parseHex("#dc143c")), "#dc143c");
    assert.strictEqual(C.toHex(C.parseHex("#abc")), "#aabbcc");
    assert.strictEqual(C.parseHex("nope"), null);
});

test("hsl round trip", () => {
    for (const hex of ["#dc143c", "#1e88e5", "#10b981", "#000000", "#ffffff", "#808080"]) {
        assert.strictEqual(C.toHex(C.hslToRgb(C.rgbToHsl(C.parseHex(hex)))), hex);
    }
});

test("withAlpha uses #AARRGGBB", () => {
    assert.strictEqual(C.withAlpha("#ff0000", 0.5), "#80ff0000");
});

const roles = ["primary", "onPrimary", "primaryContainer", "onPrimaryContainer", "secondary", "secondaryContainer", "tertiary", "accent", "onAccent",
    "background", "surface", "surfaceContainerLow", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest", "onSurface", "onSurfaceVariant", "outline", "outlineVariant", "error"];

for (const preset of P.order) {
    for (const dark of [true, false]) {
        const name = `${preset}/${dark ? "dark" : "light"}`;
        const r = C.generate(P.get(preset), {}, dark);

        test(`${name}: every role is a colour`, () => {
            for (const role of roles)
                assert.ok(C.isColor(r[role]), `${role} = ${r[role]}`);
        });

        // WCAG AA (4.5:1) for body text, 3:1 for large text / icons.
        test(`${name}: readable text`, () => {
            const pairs = [
                ["onSurface", "surface", 7], ["onSurface", "surfaceContainerHigh", 4.5], ["onSurfaceVariant", "surfaceContainer", 4.5],
                ["onPrimary", "primary", 4.5], ["onPrimaryContainer", "primaryContainer", 4.5], ["onSecondaryContainer", "secondaryContainer", 4.5],
                ["onTertiaryContainer", "tertiaryContainer", 4.5], ["onAccent", "accent", 3], ["primary", "surface", 3]
            ];
            for (const [fg, bg, min] of pairs) {
                const c = C.contrast(r[fg], r[bg]);
                assert.ok(c >= min, `${fg} on ${bg} = ${c.toFixed(2)} < ${min}`);
            }
        });

        test(`${name}: surfaces are ordered`, () => {
            const L = k => C.luminance(r[k]);
            const seq = ["surfaceContainerLow", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest"];
            for (let i = 1; i < seq.length; i++)
                assert.ok(dark ? L(seq[i]) > L(seq[i - 1]) : L(seq[i]) < L(seq[i - 1]), `${seq[i]} vs ${seq[i - 1]}`);
        });
    }
}

test("crimson dark surfaces are burgundy (red hue)", () => {
    const r = C.generate(P.get("crimson"), {}, true);
    const h = C.hsl(r.surface).h * 360;
    assert.ok(h > 330 || h < 15, `hue ${h}`);
});

test("overrides win over the preset", () => {
    const r = C.generate(P.get("crimson"), { primary: "#00ff00", background: "#101010", surface: "" }, true);
    assert.ok(C.hsl(r.primary).h * 360 > 100 && C.hsl(r.primary).h * 360 < 140);
    assert.strictEqual(r.background, "#101010");
});

test("unknown preset falls back to crimson", () => {
    assert.strictEqual(P.get("does-not-exist").name, "Crimson Red");
    assert.strictEqual(P.list().length, P.order.length);
});

// --- helpers ---------------------------------------------------------------
test("nmcli terse splitting handles escapes", () => {
    // JSON compare: arrays from the vm context have a different prototype.
    const eq = (a, b) => assert.strictEqual(JSON.stringify(a), JSON.stringify(b));
    eq(U.splitTerse("*:Kafe\\: Misafir:54:"), ["*", "Kafe: Misafir", "54", ""]);
    eq(U.splitTerse("a\\\\b:c"), ["a\\b", "c"]);
});

test("fuzzy ranking", () => {
    assert.ok(U.fuzzyScore("fire", "Firefox") > U.fuzzyScore("fire", "Bonfire Manager"));
    assert.ok(U.fuzzyScore("code", "Visual Studio Code") > 0);
    assert.ok(U.fuzzyScore("ffx", "Firefox") > 0);
    assert.strictEqual(U.fuzzyScore("xyz", "Firefox"), 0);
});

test("formatting", () => {
    assert.strictEqual(U.formatBytes(512), "512 KiB");
    assert.strictEqual(U.formatBytes(16 * 1024 * 1024), "16 GiB");
    assert.strictEqual(U.formatDuration(3 * 3600 + 120), "3h 2m");
    assert.strictEqual(U.percent(0.426), "43%");
});

console.log(`${passed} passed${process.exitCode ? ", some FAILED" : ""}`);
