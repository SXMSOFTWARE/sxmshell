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

test("surfaces and text stay neutral by default (graphite), whatever the preset", () => {
    for (const preset of P.order)
        for (const dark of [true, false]) {
            const r = C.generate(P.get(preset), {}, dark);
            for (const role of ["background", "surface", "surfaceContainer", "surfaceContainerHighest", "onSurface", "onSurfaceVariant", "outlineVariant"])
                assert.ok(C.hsl(r[role]).s <= 0.12, `${preset}/${dark ? "dark" : "light"} ${role} ${r[role]} s=${C.hsl(r[role]).s.toFixed(2)}`);
        }
});

test("surface tint 1 brings back the preset's hue (crimson -> burgundy)", () => {
    const r = C.generate(P.get("crimson"), {}, true, 1);
    const h = C.hsl(r.surface).h * 360;
    assert.ok(h > 330 || h < 15, `hue ${h}`);
    assert.ok(C.hsl(r.surface).s > 0.3, `s ${C.hsl(r.surface).s}`);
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


// ---- Cat geometry (components/mascot/CatPaths.js) -------------------------
function tryLoad(file) {
    try {
        return load(file);
    } catch (e) {
        return { __error: e.message };
    }
}
const CAT = tryLoad("components/mascot/CatPaths.js");

function needCat() {
    assert.ok(!CAT.__error, "CatPaths.js did not load: " + CAT.__error);
}

test("cat paths use only absolute M L C Q Z commands", () => {
    needCat();
    for (const [name, d] of Object.entries(CAT.parts)) {
        assert.match(d, /^[MLCQZ0-9.,\s-]+$/, name);
        assert.ok(d.trim().startsWith("M"), name + " starts with M");
    }
});

test("cat paths stay inside the viewBox", () => {
    needCat();
    for (const [name, d] of Object.entries(CAT.parts)) {
        const b = CAT.bbox(d);
        assert.ok(b.x0 >= 0 && b.y0 >= 0 && b.x1 <= CAT.viewBox.w && b.y1 <= CAT.viewBox.h, `${name} ${JSON.stringify(b)}`);
    }
});

test("cat keeps the logo's asymmetry", () => {
    needCat();
    const area = b => (b.x1 - b.x0) * (b.y1 - b.y0);
    assert.ok(CAT.bbox(CAT.parts.earL).y0 < CAT.bbox(CAT.parts.earR).y0, "left ear taller");
    assert.ok(area(CAT.bbox(CAT.parts.eyeL)) > area(CAT.bbox(CAT.parts.eyeR)), "left eye bigger");
    assert.ok(CAT.bbox(CAT.parts.dripMain).y1 > CAT.bbox(CAT.parts.dripSide).y1, "main drip longer");
});

test("cat pupils sit inside their eyes", () => {
    needCat();
    for (const [p, e] of [[CAT.pupilL, CAT.parts.eyeL], [CAT.pupilR, CAT.parts.eyeR]]) {
        const b = CAT.bbox(e);
        assert.ok(p.cx - p.rx >= b.x0 && p.cx + p.rx <= b.x1 && p.cy - p.ry >= b.y0 && p.cy + p.ry <= b.y1);
    }
});


// ---- Moment rules (core/Moments.js) ---------------------------------------
const M = tryLoad("core/Moments.js");
function needM() {
    assert.ok(!M.__error, "Moments.js did not load: " + M.__error);
}

test("badgeText caps at 9+", () => {
    needM();
    assert.strictEqual(M.badgeText(0), "");
    assert.strictEqual(M.badgeText(-2), "");
    assert.strictEqual(M.badgeText(1), "+1");
    assert.strictEqual(M.badgeText(9), "+9");
    assert.strictEqual(M.badgeText(10), "9+");
});

test("momentsEnabled needs intensity, speed, no fullscreen and visibility", () => {
    needM();
    const base = { intensity: "subtle", speed: 1, fullscreen: false, visible: true };
    assert.strictEqual(M.momentsEnabled(base), true);
    assert.strictEqual(M.momentsEnabled(Object.assign({}, base, { intensity: "full" })), true);
    assert.strictEqual(M.momentsEnabled(Object.assign({}, base, { intensity: "off" })), false);
    assert.strictEqual(M.momentsEnabled(Object.assign({}, base, { speed: 0 })), false);
    assert.strictEqual(M.momentsEnabled(Object.assign({}, base, { fullscreen: true })), false);
    assert.strictEqual(M.momentsEnabled(Object.assign({}, base, { visible: false })), false);
});

test("moodFor priority: dnd > tired > loading > hovered > idle", () => {
    needM();
    const s = o => M.moodFor(Object.assign({ dnd: false, batteryPct: 80, charging: false, loading: false, hovered: false }, o));
    assert.strictEqual(s({}), "idle");
    assert.strictEqual(s({ hovered: true }), "curious");
    assert.strictEqual(s({ loading: true, hovered: true }), "alert");
    assert.strictEqual(s({ batteryPct: 14, loading: true }), "tired");
    assert.strictEqual(s({ batteryPct: 15 }), "idle");
    assert.strictEqual(s({ batteryPct: 5, charging: true }), "idle");
    assert.strictEqual(s({ dnd: true, batteryPct: 5 }), "sleepy");
    assert.strictEqual(s({ batteryPct: -1 }), "idle", "no battery");
});

test("peekDecision: dnd blocks unless critical, peeking updates", () => {
    needM();
    const d = o => M.peekDecision(Object.assign({ enabled: true, dnd: false, critical: false, peeking: false }, o));
    assert.strictEqual(d({}), "start");
    assert.strictEqual(d({ enabled: false }), "none");
    assert.strictEqual(d({ dnd: true }), "none");
    assert.strictEqual(d({ dnd: true, critical: true }), "start");
    assert.strictEqual(d({ peeking: true }), "update");
    assert.strictEqual(d({ peeking: true, dnd: true }), "none");
});

test("nextBlinkDelay stays in 8..20 s", () => {
    needM();
    assert.strictEqual(M.nextBlinkDelay(0), 8000);
    assert.strictEqual(M.nextBlinkDelay(1), 20000);
    assert.strictEqual(M.nextBlinkDelay(0.5), 14000);
    assert.strictEqual(M.nextBlinkDelay(7), 20000);
});

test("islandState priority: osd > notification > media > idle", () => {
    needM();
    assert.strictEqual(M.islandState({ osd: false, notification: false, media: false }), "idle");
    assert.strictEqual(M.islandState({ osd: false, notification: false, media: true }), "media");
    assert.strictEqual(M.islandState({ osd: false, notification: true, media: true }), "notification");
    assert.strictEqual(M.islandState({ osd: true, notification: true, media: true }), "osd");
});


// ---- Layouts (layouts/Layouts.js + layouts/*.json) ------------------------
const L = tryLoad("layouts/Layouts.js");
function needL() {
    assert.ok(!L.__error, "Layouts.js did not load: " + L.__error);
}
function readLayout(id) {
    return JSON.parse(fs.readFileSync(path.join(__dirname, "..", "layouts", id + ".json"), "utf8"));
}
const KNOWN = ["launcher", "workspaces", "activewindow", "clock", "system", "gpu", "tray", "network", "bluetooth", "audio", "battery", "media", "notifications", "privacy", "status", "keyboard", "controlcenter"];

test("layout merge: objects deep-merge, arrays replace", () => {
    needL();
    const def = { id: "x", shells: { topbar: { enabled: true, style: "split" } }, bar: { left: ["a", "b"], right: ["c"] } };
    const m = L.merge(def, { shells: { topbar: { style: "islands" } }, bar: { left: ["z"] } });
    assert.strictEqual(m.shells.topbar.enabled, true);
    assert.strictEqual(m.shells.topbar.style, "islands");
    assert.strictEqual(JSON.stringify(m.bar.left), '["z"]');
    assert.strictEqual(JSON.stringify(m.bar.right), '["c"]');
    assert.strictEqual(def.shells.topbar.style, "split", "input not mutated");
    assert.strictEqual(L.merge(def, null).bar.left.length, 2);
    assert.strictEqual(L.merge(def, "junk").bar.left.length, 2);
});

test("layout merge keeps the layout's object when an override is not one, and warns", () => {
    needL();
    const def = { id: "x", shells: { topbar: { enabled: true }, dock: { enabled: true } }, bar: { left: ["a"], right: ["c"] } };
    const warnings = [];
    const m = L.merge(def, { bar: "x", shells: { dock: "no" } }, warnings);
    assert.strictEqual(JSON.stringify(m.bar), JSON.stringify(def.bar));
    assert.strictEqual(m.shells.dock.enabled, true);
    assert.strictEqual(m.shells.topbar.enabled, true);
    assert.ok(warnings.some(w => w.indexOf("bar") >= 0), warnings.join("; "));
    assert.ok(warnings.some(w => w.indexOf("shells.dock") >= 0), warnings.join("; "));
    const w2 = [];
    assert.strictEqual(L.merge(def, { shells: ["dock"] }, w2).shells.dock.enabled, true);
    assert.strictEqual(w2.length, 1);
});

test("layout validate drops unknown sections and fixes non-arrays", () => {
    needL();
    const r = L.validate({ id: "x", bar: { left: ["audio", "nope"], center: "clock", right: null } }, KNOWN);
    assert.strictEqual(JSON.stringify(r.def.bar.left), '["audio"]');
    assert.strictEqual(JSON.stringify(r.def.bar.center), "[]");
    assert.strictEqual(JSON.stringify(r.def.bar.right), "[]");
    assert.ok(r.warnings.length >= 2, r.warnings.join("; "));
    assert.ok(r.warnings.some(w => w.indexOf("nope") >= 0));
});

test("layout resolve falls back to catisland", () => {
    needL();
    const defs = { catisland: { id: "catisland" }, islands: { id: "islands" } };
    assert.strictEqual(L.resolve("islands", defs).id, "islands");
    assert.strictEqual(L.resolve("frame", defs).id, "catisland");
    assert.strictEqual(L.resolve("", defs).id, "catisland");
    assert.strictEqual(L.resolve(undefined, defs).id, "catisland");
});

test("built-in layouts are valid", () => {
    needL();
    for (const id of ["catisland", "islands", "minimal", "classic", "frame", "dockcentric"]) {
        const def = readLayout(id);
        assert.strictEqual(def.id, id);
        const r = L.validate(def, KNOWN);
        assert.strictEqual(r.warnings.length, 0, id + ": " + r.warnings.join("; "));
        for (const k of ["topbar", "island", "dock"])
            assert.strictEqual(typeof def.shells[k].enabled, "boolean", id + " " + k);
    }
    const ci = readLayout("catisland");
    assert.strictEqual(ci.shells.island.enabled, true);
    assert.strictEqual(ci.shells.topbar.style, "split");
    assert.strictEqual(ci.notifications.popups, false);
    assert.strictEqual(ci.bar.center.length, 0);
    const is = readLayout("islands");
    assert.strictEqual(is.shells.island.enabled, false);
    assert.strictEqual(is.notifications.popups, true);
    assert.strictEqual(JSON.stringify(is.bar.center), '["clock"]');
    const mi = readLayout("minimal");
    assert.strictEqual(mi.shells.topbar.style, "strip");
    assert.strictEqual(mi.shells.dock.enabled, false);
    assert.strictEqual(mi.shells.island.enabled, false);
    assert.ok(mi.bar.left.indexOf("launcher") >= 0, "minimal keeps a way to the launcher");
    const cl = readLayout("classic");
    assert.strictEqual(cl.shells.topbar.style, "strip");
    assert.strictEqual(cl.shells.dock.enabled, true);
    assert.strictEqual(cl.notifications.popups, true);
    const fr = readLayout("frame");
    assert.strictEqual(fr.shells.topbar.style, "strip");
    assert.strictEqual(fr.shells.frame.enabled, true);
    assert.ok(fr.shells.frame.thickness > 0 && fr.shells.frame.radius > 0);
    const dc = readLayout("dockcentric");
    assert.strictEqual(dc.shells.topbar.enabled, false);
    assert.strictEqual(dc.shells.dock.enabled, true);
    assert.ok(dc.shells.dock.trailing.indexOf("clock") >= 0, "dock-centric keeps a clock");
    assert.ok(dc.shells.dock.trailing.indexOf("controlcenter") >= 0, "dock-centric keeps the control center");
});

test("layout validate checks the dock's section lists too", () => {
    needL();
    const r = L.validate({ bar: {}, shells: { dock: { enabled: true, leading: "clock", trailing: ["clock", "nope"] } } }, KNOWN);
    assert.strictEqual(JSON.stringify(r.def.shells.dock.trailing), '["clock"]');
    assert.strictEqual(JSON.stringify(r.def.shells.dock.leading), "[]");
    assert.strictEqual(r.warnings.length, 2);
    const plainDock = L.validate({ bar: {}, shells: { dock: { enabled: true } } }, KNOWN);
    assert.strictEqual(plainDock.def.shells.dock.trailing, undefined, "no lists are invented");
});

test("panels open from the edge the shell lives on", () => {
    needL();
    const top = { shells: { topbar: { enabled: true }, dock: { enabled: true } } };
    const dockOnly = { shells: { topbar: { enabled: false }, dock: { enabled: true } } };
    assert.strictEqual(L.panelEdge(top, "top", "bottom"), "top");
    assert.strictEqual(L.panelEdge(top, "bottom", "bottom"), "bottom");
    assert.strictEqual(L.panelEdge(dockOnly, "top", "bottom"), "bottom");
    assert.strictEqual(L.panelEdge(dockOnly, "top", "left"), "top");
});

test("LayoutManager loads every layout file", () => {
    const src = fs.readFileSync(path.join(__dirname, "..", "core", "LayoutManager.qml"), "utf8");
    const files = fs.readdirSync(path.join(__dirname, "..", "layouts")).filter(f => f.endsWith(".json")).map(f => f.slice(0, -5));
    for (const id of files)
        assert.ok(src.indexOf('"' + id + '"') >= 0, "builtIn misses " + id);
});


// ---- Cat icons (components/icons/CatIcons.js) -----------------------------
const ICONS = tryLoad("components/icons/CatIcons.js");
const ICON_NAMES = ["launcher", "bell-cat", "bell-cat-dot", "bell-cat-zzz", "loading", "empty", "no-results", "offline",
    "battery-low", "lock", "sleep", "power", "settings", "error", "paw", "cat-face"];

test("cat icon set has exactly the 16 names", () => {
    assert.ok(!ICONS.__error, ICONS.__error);
    assert.strictEqual(JSON.stringify(Object.keys(ICONS.icons).sort()), JSON.stringify(ICON_NAMES.slice().sort()));
});

test("cat icon paths are valid and fit 24x24", () => {
    assert.ok(!ICONS.__error, ICONS.__error);
    for (const name of ICON_NAMES) {
        const d = ICONS.icons[name];
        assert.match(d, /^[MLCQZ0-9.,\s-]+$/, name);
        const b = CAT.bbox(d);
        assert.ok(b.x0 >= 0 && b.y0 >= 0 && b.x1 <= 24 && b.y1 <= 24, `${name} ${JSON.stringify(b)}`);
    }
});

test("cat icon holes wind opposite to their shapes", () => {
    assert.ok(!ICONS.__error, ICONS.__error);
    // signed area of a polygon through the on-curve points
    assert.ok(ICONS.signedArea(ICONS.circle(12, 12, 5)) > 0);
    assert.ok(ICONS.signedArea(ICONS.circle(12, 12, 5, true)) < 0);
    assert.ok(ICONS.signedArea(ICONS.rect(2, 2, 4, 4)) > 0);
    assert.ok(ICONS.signedArea(ICONS.rect(2, 2, 4, 4, true)) < 0);
});

// ---- Arch system info and updates (core/Arch.js) ----
const A = tryLoad("core/Arch.js");

test("parseUpdates reads checkupdates and AUR helper lines", () => {
    assert.ok(!A.__error, "Arch.js did not load: " + A.__error);
    const out = "linux 6.12.3.arch1-1 -> 6.12.4.arch1-1\nmesa 1:24.2.7-1 -> 1:24.3.1-1\n\nyay-bin 12.4.1-1 -> 12.4.2-1 [ignored]\n";
    const u = A.parseUpdates(out);
    assert.strictEqual(u.length, 3);
    assert.strictEqual(u[0].name, "linux");
    assert.strictEqual(u[0].from, "6.12.3.arch1-1");
    assert.strictEqual(u[0].to, "6.12.4.arch1-1");
    assert.strictEqual(u[2].ignored, true);
    assert.strictEqual(A.parseUpdates("").length, 0);
    assert.strictEqual(A.parseUpdates("garbage line\n").length, 0);
});

test("parseSysInfo reads kernel, host, distro and package count", () => {
    const i = A.parseSysInfo("6.12.4-arch1-1\nthinkpad\nID=arch\nPRETTY_NAME=\"Arch Linux\"\n1184\n");
    assert.strictEqual(i.kernel, "6.12.4-arch1-1");
    assert.strictEqual(i.host, "thinkpad");
    assert.strictEqual(i.distroId, "arch");
    assert.strictEqual(i.distro, "Arch Linux");
    assert.strictEqual(i.packages, 1184);
    const none = A.parseSysInfo("6.1.0\nbox\nID=debian\nPRETTY_NAME=\"Debian GNU/Linux 12\"\n0\n");
    assert.strictEqual(none.packages, 0);
    assert.strictEqual(A.parseSysInfo("").kernel, "");
});

test("updatesLabel says how many, quietly", () => {
    assert.strictEqual(A.updatesLabel(0), "up to date");
    assert.strictEqual(A.updatesLabel(1), "1 update");
    assert.strictEqual(A.updatesLabel(42), "42 updates");
    assert.strictEqual(A.updatesLabel(-1), "not checked");
});

// ---- Theme import (themes/Import.js) ----
const I = tryLoad("themes/Import.js");

test("parseMatugen picks the scheme for the mode", () => {
    assert.ok(!I.__error, "Import.js did not load: " + I.__error);
    const j = JSON.stringify({ colors: {
        dark: { primary: "#ffb3b5", secondary: "#e6bdbd", tertiary: "#e6c08d", surface: "#1a1111" },
        light: { primary: "#904a4c", secondary: "#775656", tertiary: "#755a2f", surface: "#fff8f7" } } });
    const d = I.parseMatugen(j, true);
    assert.strictEqual(d.primary, "#ffb3b5");
    assert.strictEqual(d.accent, "#ffb3b5");
    assert.strictEqual(I.parseMatugen(j, false).primary, "#904a4c");
    assert.strictEqual(I.parseMatugen("not json", true), null);
    assert.strictEqual(I.parseMatugen("{}", true), null);
});

test("parsePywal maps colors.json to seeds", () => {
    const j = JSON.stringify({ special: { background: "#0f1014" }, colors: { color0: "#0f1014", color1: "#b0505a", color2: "#5f8a6a", color3: "#c49a5a", color4: "#4f6fa0", color5: "#8a6aa0", color6: "#5a9aa0", color7: "#d0d0d0" } });
    const w = I.parsePywal(j);
    assert.strictEqual(w.primary, "#b0505a");
    assert.strictEqual(w.accent, "#b0505a");
    assert.strictEqual(w.secondary, "#8a6aa0");
    assert.strictEqual(w.tertiary, "#5a9aa0");
    assert.strictEqual(I.parsePywal("[]"), null);
});

test("parseBase16 reads YAML schemes, quoted or not, with or without #", () => {
    const y = 'scheme: "Gruvbox dark"\nauthor: "x"\nbase00: "282828"\nbase01: 3c3836\nbase08: "#fb4934" # red\nbase0C: "8ec07c"\nbase0D: 83a598\nbase0E: "d3869b"\n';
    const b = I.parseBase16(y);
    assert.strictEqual(b.name, "Gruvbox dark");
    assert.strictEqual(b.accent, "#fb4934");
    assert.strictEqual(b.primary, "#fb4934");
    assert.strictEqual(b.secondary, "#d3869b");
    assert.strictEqual(b.tertiary, "#8ec07c");
    // base16 v0.11 "palette:" nesting
    const y2 = 'name: "Nord"\npalette:\n  base08: "#bf616a"\n  base0C: "#88c0d0"\n  base0D: "#81a1c1"\n  base0E: "#b48ead"\n';
    assert.strictEqual(I.parseBase16(y2).accent, "#bf616a");
    assert.strictEqual(I.parseBase16("hello: world"), null);
});

test("wallpaper path from swww and hyprpaper", () => {
    assert.strictEqual(I.parseSwwwQuery("eDP-1: 1920x1080, scale: 1, currently displaying: image: /home/sxm/Pictures/wall.png\n"), "/home/sxm/Pictures/wall.png");
    assert.strictEqual(I.parseSwwwQuery(": eDP-1: 1920x1080, scale: 1, currently displaying: image: /a b/c.jpg"), "/a b/c.jpg");
    assert.strictEqual(I.parseHyprpaperActive("eDP-1 = /home/sxm/wall.jpg\nHDMI-A-1 = /home/sxm/other.jpg\n"), "/home/sxm/wall.jpg");
    assert.strictEqual(I.parseSwwwQuery("eDP-1: color: 000000"), "");
    assert.strictEqual(I.parseHyprpaperActive("no wallpapers active"), "");
});

// --- calendar ----------------------------------------------------------------
const CAL = tryLoad("core/Calendar.js");
// Objects from the vm context have another realm's prototypes.
const plain = x => JSON.parse(JSON.stringify(x));

test("monthGrid: six full weeks, Monday first, December 2026", () => {
    const g = CAL.monthGrid(2026, 11, 1, "2026-12-09");
    assert.strictEqual(g.length, 42);
    // 1 Dec 2026 is a Tuesday: the grid opens on Monday 30 Nov.
    assert.deepStrictEqual([g[0].day, g[0].inMonth, g[0].iso], [30, false, "2026-11-30"]);
    assert.deepStrictEqual([g[1].day, g[1].inMonth], [1, true]);
    const today = g.filter(c => c.today);
    assert.strictEqual(today.length, 1);
    assert.strictEqual(today[0].iso, "2026-12-09");
    assert.strictEqual(g.filter(c => c.inMonth).length, 31);
    assert.strictEqual(g[41].iso, "2027-01-10");
});

test("monthGrid: Sunday first, and a month that starts on the first weekday", () => {
    // 1 Feb 2026 is a Sunday.
    const g = CAL.monthGrid(2026, 1, 0, "");
    assert.deepStrictEqual([g[0].day, g[0].inMonth], [1, true]);
    assert.strictEqual(g.filter(c => c.inMonth).length, 28);
    assert.strictEqual(g.filter(c => c.today).length, 0);
    // weekend flag follows the real weekday, not the column
    assert.strictEqual(g[0].weekend, true);
    assert.strictEqual(g[1].weekend, false);
});

test("monthGrid: leap February", () => {
    assert.strictEqual(CAL.monthGrid(2028, 1, 1, "").filter(c => c.inMonth).length, 29);
});

test("isoWeek", () => {
    assert.strictEqual(CAL.isoWeek(2026, 11, 9), 50);
    assert.strictEqual(CAL.isoWeek(2027, 0, 1), 53); // Friday 1 Jan 2027 belongs to 2026-W53
    assert.strictEqual(CAL.isoWeek(2026, 0, 1), 1);
});

test("weekdayNames rotate with the first day", () => {
    assert.deepStrictEqual(plain(CAL.weekdayNames(1)), ["mo", "tu", "we", "th", "fr", "sa", "su"]);
    assert.deepStrictEqual(plain(CAL.weekdayNames(0).slice(0, 2)), ["su", "mo"]);
});

// --- weather -----------------------------------------------------------------
const W = tryLoad("core/Weather.js");

test("WMO codes map to a word and an icon", () => {
    assert.deepStrictEqual([W.describe(0).label, W.describe(0).icon], ["clear", "clear_day"]);
    assert.strictEqual(W.describe(0, false).icon, "clear_night");
    assert.strictEqual(W.describe(61).label, "rain");
    assert.strictEqual(W.describe(75).label, "snow");
    assert.strictEqual(W.describe(95).label, "thunder");
    assert.strictEqual(W.describe(3).label, "overcast");
    assert.strictEqual(W.describe(45).label, "fog");
    assert.strictEqual(W.describe(999).label, "unknown");
});

test("parseForecast reads open-meteo current + daily", () => {
    const j = JSON.stringify({
        current: { time: "2026-12-09T17:45", temperature_2m: 3.46, apparent_temperature: -0.2, weather_code: 61, is_day: 0, wind_speed_10m: 14.2 },
        current_units: { temperature_2m: "°C", wind_speed_10m: "km/h" },
        daily: {
            time: ["2026-12-09", "2026-12-10", "2026-12-11"],
            weather_code: [61, 3, 0],
            temperature_2m_max: [5.1, 6.9, 4.4],
            temperature_2m_min: [-1.2, 1.5, -3.6],
            precipitation_probability_max: [80, 20, 0]
        }
    });
    const f = W.parseForecast(j);
    assert.strictEqual(f.temp, 3);
    assert.strictEqual(f.feels, 0);
    assert.strictEqual(f.label, "rain");
    assert.strictEqual(f.icon, "rainy");
    assert.strictEqual(f.unit, "°C");
    assert.strictEqual(f.wind, 14);
    assert.strictEqual(f.days.length, 3);
    assert.deepStrictEqual([f.days[0].high, f.days[0].low, f.days[0].rain], [5, -1, 80]);
    assert.strictEqual(f.days[2].label, "clear");
    assert.strictEqual(f.days[1].date, "2026-12-10");
    assert.strictEqual(W.parseForecast("{}"), null);
    assert.strictEqual(W.parseForecast("not json"), null);
});

test("parseLocation: coordinates or a geocoding result", () => {
    assert.deepStrictEqual(plain(W.parseCoords("41.01, 28.97")), { lat: 41.01, lon: 28.97 });
    assert.deepStrictEqual(plain(W.parseCoords("-33.9,18.4")), { lat: -33.9, lon: 18.4 });
    assert.strictEqual(W.parseCoords("Istanbul"), null);
    assert.strictEqual(W.parseCoords("95, 10"), null);
    const g = JSON.stringify({ results: [{ name: "Istanbul", latitude: 41.01384, longitude: 28.94966, country: "Türkiye" }] });
    assert.deepStrictEqual(plain(W.parseGeocode(g)), { lat: 41.01384, lon: 28.94966, name: "Istanbul" });
    assert.strictEqual(W.parseGeocode('{"generationtime_ms":0.3}'), null);
});

test("forecastUrl asks for what the calendar shows, in the chosen units", () => {
    const u = W.forecastUrl(41.01, 28.97, "imperial");
    assert.ok(u.startsWith("https://api.open-meteo.com/v1/forecast?"));
    assert.ok(u.includes("latitude=41.01") && u.includes("longitude=28.97"));
    assert.ok(u.includes("temperature_unit=fahrenheit") && u.includes("wind_speed_unit=mph"));
    assert.ok(u.includes("current=") && u.includes("daily=") && u.includes("timezone=auto"));
    assert.ok(!W.forecastUrl(1, 2, "metric").includes("fahrenheit"));
    assert.strictEqual(W.geocodeUrl("São Paulo"), "https://geocoding-api.open-meteo.com/v1/search?count=1&name=S%C3%A3o%20Paulo");
});

// --- profile -----------------------------------------------------------------
const PR = tryLoad("core/Profile.js");

test("realName reads the GECOS field of a passwd line", () => {
    assert.ok(!PR.__error, "Profile.js did not load: " + PR.__error);
    assert.strictEqual(PR.realName("sxm:x:1000:1000:Deniz Kaya,,,:/home/sxm:/bin/zsh"), "Deniz Kaya");
    assert.strictEqual(PR.realName("sxm:x:1000:1000::/home/sxm:/bin/bash"), "");
    assert.strictEqual(PR.realName(""), "");
});

test("displayName prefers the setting, then GECOS, then the login", () => {
    assert.strictEqual(PR.displayName("Deniz", "Deniz Kaya", "sxm"), "Deniz");
    assert.strictEqual(PR.displayName("  ", "Deniz Kaya", "sxm"), "Deniz Kaya");
    assert.strictEqual(PR.displayName("", "", "sxm"), "sxm");
});

test("imageFiles keeps images, newest first, without hidden files", () => {
    const out = "1700000300.5 /home/sxm/Pictures/b.png\n1700000100.0 /home/sxm/Pictures/a.JPG\n1700000200 /home/sxm/Pictures/notes.txt\n1700000400 /home/sxm/Pictures/.thumb.png\n1700000250 /home/sxm/Pictures/space name.webp\n\n";
    assert.deepStrictEqual(plain(PR.imageFiles(out)), ["/home/sxm/Pictures/b.png", "/home/sxm/Pictures/space name.webp", "/home/sxm/Pictures/a.JPG"]);
    assert.strictEqual(PR.imageFiles("").length, 0);
});

test("expandHome", () => {
    assert.strictEqual(PR.expandHome("~/Pictures/me.png", "/home/sxm"), "/home/sxm/Pictures/me.png");
    assert.strictEqual(PR.expandHome("/etc/x", "/home/sxm"), "/etc/x");
    assert.strictEqual(PR.expandHome("", "/home/sxm"), "");
});

test("initials for the photo-less fallback", () => {
    assert.strictEqual(PR.initials("Deniz Kaya"), "DK");
    assert.strictEqual(PR.initials("sxm"), "S");
    assert.strictEqual(PR.initials("  çağrı   öz  "), "ÇÖ");
    assert.strictEqual(PR.initials(""), "");
});

// --- clipboard ---------------------------------------------------------------
const CB = tryLoad("core/Clipboard.js");

test("parseList reads cliphist list output, text and images", () => {
    assert.ok(!CB.__error, "Clipboard.js did not load: " + CB.__error);
    const out = "42\tgit push -u origin main\n41\t[[ binary data 118 KiB png 1920x1080 ]]\n40\t  indented   text\twith tab\n\n39\t\n";
    const l = CB.parseList(out);
    assert.strictEqual(l.length, 4);
    assert.deepStrictEqual([l[0].id, l[0].text, l[0].image], ["42", "git push -u origin main", false]);
    assert.strictEqual(l[0].line, "42\tgit push -u origin main");
    assert.strictEqual(l[1].image, true);
    assert.deepStrictEqual([l[1].format, l[1].width, l[1].height, l[1].size], ["png", 1920, 1080, "118 KiB"]);
    assert.strictEqual(l[2].text, "indented text with tab");
    assert.strictEqual(l[3].text, "");
});

test("filter matches text case-insensitively and images by 'image'", () => {
    const l = CB.parseList("3\tHello World\n2\t[[ binary data 2 KiB jpeg 10x10 ]]\n1\tsudo pacman -Syu\n");
    assert.deepStrictEqual(plain(CB.filter(l, "").map(e => e.id)), ["3", "2", "1"]);
    assert.deepStrictEqual(plain(CB.filter(l, "world").map(e => e.id)), ["3"]);
    assert.deepStrictEqual(plain(CB.filter(l, "image").map(e => e.id)), ["2"]);
    assert.deepStrictEqual(plain(CB.filter(l, "PAC syu").map(e => e.id)), ["1"]);
});

test("kind guesses what a text entry is, for its icon", () => {
    assert.strictEqual(CB.kind("https://archlinux.org/news/"), "link");
    assert.strictEqual(CB.kind("#dc143c"), "color");
    assert.strictEqual(CB.kind("/home/sxm/Pictures/a.png"), "path");
    assert.strictEqual(CB.kind("just words"), "text");
});

test("clipboard pins: full text kept, listed first, not shown twice", () => {
    const pins = CB.pinned(["git commit\n  --amend", "ls"]);
    assert.strictEqual(pins.length, 2);
    assert.deepStrictEqual([pins[0].id, pins[0].text, pins[0].full, pins[0].pinned], ["pin0", "git commit --amend", "git commit\n  --amend", true]);
    const hist = CB.parseList("9\tls\n8\t[[ binary data 2 KiB png 4x4 ]]\n7\tpwd\n");
    assert.strictEqual(plain(CB.merge(pins, hist).map(e => e.id)).join(","), "pin0,pin1,8,7");
    assert.strictEqual(CB.merge([], hist).length, 3);
});

test("clipboard togglePin: newest first, toggles off, skips blanks, capped", () => {
    assert.strictEqual(plain(CB.togglePin(["a"], "b")).join(","), "b,a");
    assert.strictEqual(plain(CB.togglePin(["a", "b"], "a")).join(","), "b");
    assert.strictEqual(CB.togglePin(["a"], "   ").length, 1);
    let l = [];
    for (let i = 0; i < 25; i++)
        l = CB.togglePin(l, "t" + i);
    assert.strictEqual(l.length, 20);
    assert.strictEqual(l[0], "t24");
});

// --- calendar events -------------------------------------------------------
const EV = tryLoad("core/Events.js");
const LT = (y, m, d, h, mi) => new Date(y, m - 1, d, h || 0, mi || 0).getTime();

test("Events.parseIcs reads title, times, all-day, place, folding and alarms", () => {
    assert.ok(!EV.__error, "Events.js did not load: " + EV.__error);
    const ics = [
        "BEGIN:VCALENDAR", "BEGIN:VEVENT", "UID:a", "SUMMARY:Takım toplantısı\\, haftalık", "DTSTART;TZID=Europe/Istanbul:20261211T143000",
        "DTEND;TZID=Europe/Istanbul:20261211T153000", "LOCATION:Oda 3", "BEGIN:VALARM", "SUMMARY:alarm text", "END:VALARM", "END:VEVENT",
        "BEGIN:VEVENT", "UID:b", "SUMMARY:Annemin doğum", "  günü", "DTSTART;VALUE=DATE:20261224", "END:VEVENT",
        "BEGIN:VEVENT", "UID:c", "SUMMARY:UTC call", "DTSTART:20261212T090000Z", "DURATION:PT45M", "END:VEVENT",
        "BEGIN:VEVENT", "UID:d", "SUMMARY:Cancelled", "DTSTART:20261212T090000", "STATUS:CANCELLED", "END:VEVENT",
        "END:VCALENDAR"
    ].join("\r\n");
    const e = EV.parseIcs(ics);
    assert.strictEqual(e.length, 3);
    assert.strictEqual(e[0].title, "Takım toplantısı, haftalık");
    assert.strictEqual(e[0].place, "Oda 3");
    assert.strictEqual(e[0].start, LT(2026, 12, 11, 14, 30));
    assert.strictEqual(e[0].end, LT(2026, 12, 11, 15, 30));
    assert.strictEqual(e[1].title, "Annemin doğum günü");
    assert.strictEqual(e[1].allDay, true);
    assert.strictEqual(e[1].end - e[1].start, 86400000);
    assert.strictEqual(e[2].start, Date.UTC(2026, 11, 12, 9, 0));
    assert.strictEqual(e[2].end - e[2].start, 45 * 60000);
});

test("Events repeats: weekly BYDAY, COUNT, UNTIL, EXDATE, monthly 31st", () => {
    const ics = [
        "BEGIN:VEVENT", "UID:w", "SUMMARY:Gym", "DTSTART:20261201T180000", "DTEND:20261201T190000", "RRULE:FREQ=WEEKLY;BYDAY=TU,TH;COUNT=4", "EXDATE:20261203T180000", "END:VEVENT",
        "BEGIN:VEVENT", "UID:d", "SUMMARY:Standup", "DTSTART:20261207T093000", "RRULE:FREQ=DAILY;UNTIL=20261209", "END:VEVENT",
        "BEGIN:VEVENT", "UID:m", "SUMMARY:Rent", "DTSTART;VALUE=DATE:20261031", "RRULE:FREQ=MONTHLY", "END:VEVENT"
    ].join("\n");
    const ev = EV.parseIcs(ics);
    const o = EV.occurrences(ev, LT(2026, 11, 1), LT(2027, 1, 1));
    const gym = o.filter(x => x.title === "Gym").map(x => x.day).join(",");
    assert.strictEqual(gym, "2026-12-01,2026-12-08,2026-12-10");
    assert.strictEqual(o.filter(x => x.title === "Standup").map(x => x.day).join(","), "2026-12-07,2026-12-08,2026-12-09");
    // October 31st repeats only in months with 31 days.
    assert.strictEqual(o.filter(x => x.title === "Rent").map(x => x.day).join(","), "2026-12-31");
});

test("Events.byDay spans multi-day events; upcoming picks running or soon", () => {
    const ev = EV.parseIcs("BEGIN:VEVENT\nSUMMARY:Trip\nDTSTART;VALUE=DATE:20261220\nDTEND;VALUE=DATE:20261223\nEND:VEVENT\nBEGIN:VEVENT\nSUMMARY:Call\nDTSTART:20261211T150000\nDTEND:20261211T153000\nEND:VEVENT\n");
    const o = EV.occurrences(ev, LT(2026, 12, 1), LT(2027, 1, 1));
    const m = EV.byDay(o);
    assert.strictEqual(Object.keys(m).filter(k => m[k].some(x => x.title === "Trip")).sort().join(","), "2026-12-20,2026-12-21,2026-12-22");
    assert.strictEqual(EV.upcoming(o, LT(2026, 12, 11, 14, 10), 3600000).title, "Call");
    assert.strictEqual(EV.upcoming(o, LT(2026, 12, 11, 15, 10), 3600000).title, "Call");
    assert.strictEqual(EV.upcoming(o, LT(2026, 12, 11, 13, 0), 3600000), null);
    assert.strictEqual(EV.upcoming(o, LT(2026, 12, 11, 16, 0), 3600000), null);
});

// --- Hyprland write queue ---------------------------------------------------
const HW = tryLoad("core/HyprWrite.js");

test("HyprWrite.enqueue keeps the newest job per key, in order", () => {
    assert.ok(!HW.__error, "HyprWrite.js did not load: " + HW.__error);
    let q = HW.enqueue([], { key: "theme", lua: "a" });
    q = HW.enqueue(q, { key: "keys", lua: "k" });
    q = HW.enqueue(q, { key: "theme", lua: "b" });
    assert.strictEqual(q.map(j => j.key + "=" + j.lua).join(","), "keys=k,theme=b");
});

test("HyprWrite.command: one script for Lua files, one batch for keywords", () => {
    const jobs = [{ key: "theme", file: "/h/t.lua", lua: "T", batch: "keyword a 1 ; keyword b 2" }, { key: "keys", file: "/h/k.lua", lua: "K", batch: "" }];
    const lua = HW.command(jobs, true);
    assert.strictEqual(lua.slice(0, 2).join(" "), "sh -c");
    assert.ok(lua[2].indexOf("hyprctl reload") >= 0);
    assert.strictEqual(lua.slice(3).join("|"), "sh|/h/t.lua|T|/h/k.lua|K");
    assert.strictEqual(HW.command(jobs, false).join("|"), "hyprctl|--batch|keyword a 1 ; keyword b 2");
    assert.strictEqual(HW.command([], true).length, 0);
    assert.strictEqual(HW.command([{ key: "x", batch: " " }], false).length, 0);
});

test("HyprWrite Lua script writes only changed files and reloads once", () => {
    const cp = require("child_process");
    const os = require("os");
    const fsx = require("fs");
    const dir = fsx.mkdtempSync(os.tmpdir() + "/hw-");
    const bin = dir + "/bin";
    fsx.mkdirSync(bin);
    fsx.writeFileSync(bin + "/hyprctl", "#!/bin/sh\necho \"$@\" >> \"" + dir + "/calls\"\n", { mode: 0o755 });
    const run = jobs => {
        const c = HW.command(jobs, true);
        return cp.spawnSync(c[0], c.slice(1), { env: Object.assign({}, process.env, { PATH: bin + ":" + process.env.PATH }) }).status;
    };
    const jobs = [{ key: "a", file: dir + "/hypr/a.lua", lua: "one" }, { key: "b", file: dir + "/hypr/b.lua", lua: "two" }];
    assert.strictEqual(run(jobs), 0);
    assert.strictEqual(fsx.readFileSync(dir + "/hypr/a.lua", "utf8"), "one");
    assert.strictEqual(fsx.readFileSync(dir + "/calls", "utf8"), "reload\n");
    assert.strictEqual(run(jobs), 0);
    assert.strictEqual(fsx.readFileSync(dir + "/calls", "utf8"), "reload\n", "unchanged files must not reload");
    jobs[1].lua = "three";
    run(jobs);
    assert.strictEqual(fsx.readFileSync(dir + "/calls", "utf8"), "reload\nreload\n");
    assert.ok(!fsx.existsSync(dir + "/hypr/a.lua.tmp"));
    fsx.rmSync(dir, { recursive: true, force: true });
});

// --- screenshot --------------------------------------------------------------
const SS = tryLoad("core/Screenshot.js");

test("fileName is sortable and local-time", () => {
    assert.ok(!SS.__error, "Screenshot.js did not load: " + SS.__error);
    assert.strictEqual(SS.fileName(new Date(2026, 11, 9, 7, 5, 3)), "Screenshot_2026-12-09_07-05-03.png");
});

test("windowBoxes lists mapped windows on visible workspaces for slurp -r", () => {
    const monitors = JSON.stringify([
        { name: "eDP-1", focused: true, activeWorkspace: { id: 2 }, specialWorkspace: { id: 0 } },
        { name: "HDMI-A-1", focused: false, activeWorkspace: { id: 5 }, specialWorkspace: { id: 0 } }
    ]);
    const clients = JSON.stringify([
        { mapped: true, hidden: false, at: [10, 40], size: [800, 600], workspace: { id: 2 }, title: "kitty" },
        { mapped: true, hidden: false, at: [1930, 0], size: [1920, 1080], workspace: { id: 5 }, title: "firefox" },
        { mapped: true, hidden: false, at: [0, 0], size: [100, 100], workspace: { id: 3 }, title: "off screen" },
        { mapped: false, hidden: false, at: [0, 0], size: [100, 100], workspace: { id: 2 }, title: "unmapped" },
        { mapped: true, hidden: true, at: [0, 0], size: [100, 100], workspace: { id: 2 }, title: "hidden" }
    ]);
    assert.strictEqual(SS.windowBoxes(clients, monitors), "10,40 800x600 kitty\n1930,0 1920x1080 firefox");
    assert.strictEqual(SS.windowBoxes("not json", monitors), "");
});

test("focusedOutput names the focused monitor", () => {
    const monitors = JSON.stringify([{ name: "eDP-1", focused: false }, { name: "DP-2", focused: true }]);
    assert.strictEqual(SS.focusedOutput(monitors), "DP-2");
    assert.strictEqual(SS.focusedOutput("[]"), "");
});

// --- wallpaper ---------------------------------------------------------------
const WP = tryLoad("core/Wallpaper.js");

test("step moves through the folder and wraps", () => {
    assert.ok(!WP.__error, "Wallpaper.js did not load: " + WP.__error);
    const l = ["/w/a.jpg", "/w/b.jpg", "/w/c.jpg"];
    assert.strictEqual(WP.step(l, "/w/b.jpg", 1), "/w/c.jpg");
    assert.strictEqual(WP.step(l, "/w/c.jpg", 1), "/w/a.jpg");
    assert.strictEqual(WP.step(l, "/w/a.jpg", -1), "/w/c.jpg");
    assert.strictEqual(WP.step(l, "/elsewhere.png", 1), "/w/a.jpg");
    assert.strictEqual(WP.step([], "/w/a.jpg", 1), "");
});

test("randomOther never returns the current wallpaper", () => {
    const l = ["/w/a.jpg", "/w/b.jpg", "/w/c.jpg"];
    for (const r of [0, 0.34, 0.5, 0.99])
        assert.notStrictEqual(WP.randomOther(l, "/w/b.jpg", r), "/w/b.jpg");
    assert.strictEqual(WP.randomOther(["/w/a.jpg"], "/w/a.jpg", 0.7), "/w/a.jpg");
    assert.strictEqual(WP.randomOther([], "", 0.2), "");
});

test("transitionPos turns a point into swww's bottom-left fractions", () => {
    assert.strictEqual(WP.transitionPos(960, 540, 1920, 1080), "0.500,0.500");
    assert.strictEqual(WP.transitionPos(0, 0, 1920, 1080), "0.000,1.000");
    assert.strictEqual(WP.transitionPos(5000, -20, 1920, 1080), "1.000,1.000");
    assert.strictEqual(WP.transitionPos(10, 10, 0, 0), "0.500,0.500");
});

// --- notification groups -----------------------------------------------------
const NG = tryLoad("core/NotifyGroups.js");

test("group collects notifications by app, newest group first", () => {
    assert.ok(!NG.__error, "NotifyGroups.js did not load: " + NG.__error);
    // history is newest first
    const h = [
        { id: 6, appName: "Discord" }, { id: 5, appName: "Firefox" },
        { id: 4, appName: "Discord" }, { id: 3, appName: "" },
        { id: 2, appName: "Discord" }, { id: 1, appName: "Firefox" }
    ];
    const g = NG.group(h);
    assert.deepStrictEqual(plain(g.map(x => [x.app, x.items.map(n => n.id)])), [
        ["Discord", [6, 4, 2]], ["Firefox", [5, 1]], ["", [3]]
    ]);
    assert.strictEqual(g[0].key, "Discord");
    assert.strictEqual(g[2].key, "#3");
});

test("group keeps notifications without an app apart", () => {
    const g = NG.group([{ id: 2, appName: "" }, { id: 1, appName: "" }]);
    assert.strictEqual(g.length, 2);
});

test("visible shows the newest one of a collapsed group, all when expanded", () => {
    const g = NG.group([{ id: 3, appName: "A" }, { id: 2, appName: "A" }, { id: 1, appName: "A" }])[0];
    assert.deepStrictEqual(plain(NG.visible(g, false).map(n => n.id)), [3]);
    assert.deepStrictEqual(plain(NG.visible(g, true).map(n => n.id)), [3, 2, 1]);
});

// --- updates window / Arch news ----------------------------------------------
const Arch = A;
test("parseUpdates marks what comes after #aur as AUR", () => {
    const l = Arch.parseUpdates("linux 6.12.3.arch1-1 -> 6.12.4.arch1-1\n#aur\nyay 12.4.1-1 -> 12.4.2-1\n");
    assert.deepStrictEqual(plain(l.map(u => [u.name, u.aur])), [["linux", false], ["yay", true]]);
});

test("versionDiff splits off the unchanged part at a separator", () => {
    assert.deepStrictEqual(plain(Arch.versionDiff("6.12.3.arch1-1", "6.12.4.arch1-1")), { same: "6.12.", from: "3.arch1-1", to: "4.arch1-1" });
    assert.deepStrictEqual(plain(Arch.versionDiff("1:24.2.7-1", "1:24.3.1-1")), { same: "1:24.", from: "2.7-1", to: "3.1-1" });
    assert.deepStrictEqual(plain(Arch.versionDiff("256.8-1", "257-1")), { same: "", from: "256.8-1", to: "257-1" });
    assert.deepStrictEqual(plain(Arch.versionDiff("133.0-1", "133.0-2")), { same: "133.0-", from: "1", to: "2" });
});

test("needsReboot flags kernels, microcode, systemd, glibc and nvidia", () => {
    for (const n of ["linux", "linux-lts", "linux-zen", "systemd", "glibc", "nvidia-dkms", "intel-ucode", "amd-ucode"])
        assert.strictEqual(Arch.needsReboot(n), true, n);
    for (const n of ["linux-headers", "linux-firmware-whence", "firefox", "systemd-ui", "mesa"])
        assert.strictEqual(Arch.needsReboot(n), false, n);
});

test("parseNews reads the archlinux.org RSS feed", () => {
    const rss = '<?xml version="1.0"?><rss><channel><title>Arch Linux: Recent news updates</title>' +
        '<item><title>Manual intervention for pacman 7.0 &amp; local repos</title><link>https://archlinux.org/news/manual-intervention-for-pacman-700/</link><description>&lt;p&gt;x&lt;/p&gt;</description><pubDate>Sat, 14 Sep 2024 12:00:00 +0000</pubDate></item>' +
        '<item><title>Valkey to replace Redis</title><link>https://archlinux.org/news/valkey-to-replace-redis/</link><pubDate>Tue, 15 Apr 2025 08:30:00 +0000</pubDate></item>' +
        '</channel></rss>';
    const n = Arch.parseNews(rss);
    assert.strictEqual(n.length, 2);
    assert.strictEqual(n[0].title, "Manual intervention for pacman 7.0 & local repos");
    assert.strictEqual(n[0].link, "https://archlinux.org/news/manual-intervention-for-pacman-700/");
    assert.strictEqual(n[0].date, Date.UTC(2024, 8, 14, 12, 0, 0));
    assert.strictEqual(n[0].intervention, true);
    assert.strictEqual(n[1].intervention, false);
    assert.deepStrictEqual(plain(Arch.parseNews("not xml")), []);
});

test("lastUpgrade reads the last full upgrade from pacman.log", () => {
    const log = "[2026-11-20T09:12:44+0300] [PACMAN] starting full system upgrade\n[2026-12-01T21:05:10+0300] [PACMAN] starting full system upgrade\n";
    assert.strictEqual(Arch.lastUpgrade(log), Date.UTC(2026, 11, 1, 18, 5, 10));
    assert.strictEqual(Arch.lastUpgrade(""), 0);
});

test("unreadNews keeps news since the last upgrade, newest first", () => {
    const news = [{ title: "old", date: 100 }, { title: "new", date: 300 }, { title: "newer", date: 400 }];
    assert.deepStrictEqual(plain(Arch.unreadNews(news, 200).map(x => x.title)), ["newer", "new"]);
    assert.deepStrictEqual(plain(Arch.unreadNews(news, 0).map(x => x.title)), []);
});

test("rfc822 parses RSS dates without Date.parse (Qt's engine cannot)", () => {
    const real = Date.parse;
    Date.parse = () => NaN;
    try {
        assert.strictEqual(Arch.rfc822("Fri, 05 Dec 2026 10:00:00 +0000"), Date.UTC(2026, 11, 5, 10, 0, 0));
        assert.strictEqual(Arch.rfc822("Sat, 4 Jan 2025 01:30:00 +0300"), Date.UTC(2025, 0, 3, 22, 30, 0));
        assert.strictEqual(Arch.rfc822("Sat, 4 Jan 2025 01:30:00 GMT"), Date.UTC(2025, 0, 4, 1, 30, 0));
        assert.ok(isNaN(Arch.rfc822("yesterday")));
        assert.strictEqual(Arch.lastUpgrade("[2026-12-01T21:05:10+0300] [PACMAN] starting full system upgrade\n"), Date.UTC(2026, 11, 1, 18, 5, 10));
        assert.strictEqual(Arch.parseNews("<item><title>t</title><pubDate>Fri, 05 Dec 2026 10:00:00 +0000</pubDate></item>").length, 1);
    } finally {
        Date.parse = real;
    }
});

// --- maintenance -------------------------------------------------------------
const MT = tryLoad("core/Maintenance.js");

test("parse reads orphans, cache, failed units and .pacnew files", () => {
    assert.ok(!MT.__error, "Maintenance.js did not load: " + MT.__error);
    const out = [
        "#orphans", "gtk2", "python-setuptools-scm",
        "#cache", "4.2G\t/var/cache/pacman/pkg",
        "#cacheclean", "==> finished dry run: 37 candidates (disk space saved: 1.32 GiB)",
        "#failed", "bluetooth-autoconnect.service loaded failed failed Bluetooth autoconnect",
        "#userfailed", "  ● syncthing.service loaded failed failed Syncthing",
        "#pacnew", "/etc/pacman.d/mirrorlist.pacnew", "/etc/locale.gen.pacnew", ""
    ].join("\n");
    const m = MT.parse(out);
    assert.deepStrictEqual(plain(m.orphans), ["gtk2", "python-setuptools-scm"]);
    assert.strictEqual(m.cacheSize, "4.2G");
    assert.deepStrictEqual(plain(m.cleanable), { count: 37, size: "1.32 GiB" });
    assert.deepStrictEqual(plain(m.failed), [{ unit: "bluetooth-autoconnect.service", user: false }, { unit: "syncthing.service", user: true }]);
    assert.deepStrictEqual(plain(m.pacnew), ["/etc/pacman.d/mirrorlist.pacnew", "/etc/locale.gen.pacnew"]);
});

test("parse treats empty sections and no paccache candidates as nothing to do", () => {
    const m = MT.parse("#orphans\n#cache\n812M\t/var/cache/pacman/pkg\n#cacheclean\n==> no candidate packages found for pruning\n#failed\n#userfailed\n#pacnew\n");
    assert.deepStrictEqual(plain(m.orphans), []);
    assert.deepStrictEqual(plain(m.cleanable), { count: 0, size: "" });
    assert.strictEqual(MT.summary(m), "nothing to do");
});

test("summary lists what needs attention", () => {
    const m = MT.parse("#orphans\na\nb\n#cacheclean\n==> finished dry run: 3 candidates (disk space saved: 120.5 MiB)\n#failed\nx.service loaded failed failed X\n#pacnew\n/etc/a.pacnew\n");
    assert.strictEqual(MT.summary(m), "2 orphans · 120.5 MiB in old packages · 1 failed unit · 1 .pacnew");
});

// --- launcher modes ------------------------------------------------------------
const LM = tryLoad("core/LauncherModes.js");

test("mode picks the prefix, apps otherwise", () => {
    assert.ok(!LM.__error, "LauncherModes.js did not load: " + LM.__error);
    const p = { command: ">" };
    assert.deepStrictEqual(plain(LM.mode("=2+2", p)), { kind: "calc", text: "2+2" });
    assert.deepStrictEqual(plain(LM.mode(":fire", p)), { kind: "emoji", text: "fire" });
    assert.deepStrictEqual(plain(LM.mode("/notes", p)), { kind: "files", text: "notes" });
    assert.deepStrictEqual(plain(LM.mode("?arch wiki", p)), { kind: "web", text: "arch wiki" });
    assert.deepStrictEqual(plain(LM.mode(">ls -la", p)), { kind: "command", text: "ls -la" });
    assert.deepStrictEqual(plain(LM.mode("@fire", p)), { kind: "windows", text: "fire" });
    assert.deepStrictEqual(plain(LM.mode("# sound", p)), { kind: "settings", text: "sound" });
    assert.deepStrictEqual(plain(LM.mode("firefox", p)), { kind: "apps", text: "firefox" });
    assert.deepStrictEqual(plain(LM.mode(">x", { command: "" })), { kind: "apps", text: ">x" });
});

test("calc evaluates arithmetic without eval", () => {
    assert.strictEqual(LM.calc("2+3*4"), 14);
    assert.strictEqual(LM.calc("(2+3)*4"), 20);
    assert.strictEqual(LM.calc("2^10"), 1024);
    assert.strictEqual(LM.calc("2^3^2"), 512);
    assert.strictEqual(LM.calc("-3 + 5"), 2);
    assert.strictEqual(LM.calc("2*-3"), -6);
    assert.strictEqual(LM.calc("10 % 4"), 2);
    assert.strictEqual(LM.calc("1,5 * 2"), 3);
    assert.strictEqual(LM.calc("3 x 4"), 12);
    assert.strictEqual(LM.calc("sqrt(16) + abs(-2)"), 6);
    assert.ok(Math.abs(LM.calc("sin(pi/2)") - 1) < 1e-12);
    assert.ok(Math.abs(LM.calc("ln(e)") - 1) < 1e-12);
    assert.strictEqual(LM.calc("log(1000)"), 3);
    assert.strictEqual(LM.calc("50%"), 0.5);
});

test("calc rejects anything that is not arithmetic", () => {
    for (const bad of ["", "2+", "(1", "1)", "alert(1)", "constructor", "2 3", "1/0", "this", "x"])
        assert.ok(Number.isNaN(LM.calc(bad)), bad);
});

test("formatNumber keeps results short", () => {
    assert.strictEqual(LM.formatNumber(14), "14");
    assert.strictEqual(LM.formatNumber(0.1 + 0.2), "0.3");
    assert.strictEqual(LM.formatNumber(1 / 3), "0.3333333333");
    assert.strictEqual(LM.formatNumber(123456789012345), "123456789012345");
    assert.strictEqual(LM.formatNumber(1e21), "1e+21");
});

test("parseEmoji reads emoji-test.txt fully-qualified lines", () => {
    const t = "# group: Smileys\n1F600 ; fully-qualified # 😀 E1.0 grinning face\n263A FE0F ; fully-qualified # ☺️ E0.6 smiling face\n263A ; unqualified # ☺ E0.6 smiling face\n1F525 ; fully-qualified # 🔥 E0.6 fire\n";
    assert.deepStrictEqual(plain(LM.parseEmoji(t)), [{ char: "😀", name: "grinning face" }, { char: "☺️", name: "smiling face" }, { char: "🔥", name: "fire" }]);
});

test("searchEmoji prefers names that start with the query", () => {
    const list = [{ char: "🚒", name: "fire engine" }, { char: "🎆", name: "fireworks" }, { char: "🔥", name: "fire" }, { char: "🧯", name: "fire extinguisher" }, { char: "😀", name: "grinning face" }];
    assert.deepStrictEqual(plain(LM.searchEmoji(list, "fire", 3).map(e => e.char)), ["🔥", "🚒", "🎆"]);
    assert.deepStrictEqual(plain(LM.searchEmoji(list, "face grin", 5).map(e => e.char)), ["😀"]);
    assert.strictEqual(LM.searchEmoji(list, "", 2).length, 2);
});

test("webUrl puts the encoded query into the template", () => {
    assert.strictEqual(LM.webUrl("https://duckduckgo.com/?q=%s", "arch wiki & hyprland"), "https://duckduckgo.com/?q=arch%20wiki%20%26%20hyprland");
    assert.strictEqual(LM.webUrl("https://example.org/search", "x"), "https://example.org/search?q=x");
    assert.strictEqual(LM.webUrl("javascript:alert(1)//%s", "x"), "");
});

// --- workspace overview --------------------------------------------------------
const OV = tryLoad("core/Overview.js");

test("build places windows on their workspace as fractions of the monitor", () => {
    assert.ok(!OV.__error, "Overview.js did not load: " + OV.__error);
    const monitors = JSON.stringify([
        { id: 0, name: "eDP-1", x: 0, y: 0, width: 2880, height: 1800, scale: 1.5, transform: 0, focused: true, activeWorkspace: { id: 2 } },
        { id: 1, name: "HDMI-A-1", x: 1920, y: 0, width: 1920, height: 1080, scale: 1, transform: 0, focused: false, activeWorkspace: { id: 7 } }
    ]);
    const clients = JSON.stringify([
        { address: "0xa", mapped: true, hidden: false, at: [0, 0], size: [960, 1200], workspace: { id: 2 }, monitor: 0, class: "kitty", title: "nvim", focusHistoryID: 1 },
        { address: "0xb", mapped: true, hidden: false, at: [960, 0], size: [960, 1200], workspace: { id: 2 }, monitor: 0, class: "firefox", title: "Arch Wiki", focusHistoryID: 0 },
        { address: "0xc", mapped: true, hidden: false, at: [1920, 0], size: [1920, 1080], workspace: { id: 7 }, monitor: 1, class: "mpv", title: "video", focusHistoryID: 2 },
        { address: "0xd", mapped: true, hidden: false, at: [0, 0], size: [100, 100], workspace: { id: -98 }, monitor: 0, class: "scratch", title: "special", focusHistoryID: 3 },
        { address: "0xe", mapped: false, hidden: false, at: [0, 0], size: [100, 100], workspace: { id: 2 }, monitor: 0, class: "x", title: "", focusHistoryID: 4 }
    ]);
    const o = OV.build(clients, monitors, 4);
    assert.deepStrictEqual(plain(o.workspaces.map(w => w.id)), [1, 2, 3, 4, 5, 6, 7]);
    assert.strictEqual(o.active, 2);
    assert.strictEqual(o.aspect, 1920 / 1200);
    const ws2 = o.workspaces[1];
    // back to front: the focused window (focusHistoryID 0) is drawn last
    assert.deepStrictEqual(plain(ws2.windows.map(w => w.address)), ["0xa", "0xb"]);
    assert.deepStrictEqual(plain([ws2.windows[1].x, ws2.windows[1].y, ws2.windows[1].w, ws2.windows[1].h]), [0.5, 0, 0.5, 1]);
    assert.deepStrictEqual(plain([o.workspaces[6].windows[0].x, o.workspaces[6].windows[0].w]), [0, 1]);
    assert.strictEqual(ws2.windows[1].cls, "firefox");
    assert.deepStrictEqual(plain(OV.build("nope", "nope", 3).workspaces.map(w => w.id)), [1, 2, 3]);
});

test("step moves through the grid and stays inside it", () => {
    assert.strictEqual(OV.step(1, "right", 10, 5), 2);
    assert.strictEqual(OV.step(5, "right", 10, 5), 5);
    assert.strictEqual(OV.step(2, "down", 10, 5), 7);
    assert.strictEqual(OV.step(7, "down", 10, 5), 7);
    assert.strictEqual(OV.step(6, "left", 10, 5), 6);
    assert.strictEqual(OV.step(8, "up", 10, 5), 3);
    assert.strictEqual(OV.step(4, "down", 6, 5), 6);
});

// --- displays --------------------------------------------------------------------
const DP = tryLoad("core/Displays.js");
const monitorsJson = JSON.stringify([
    { id: 0, name: "eDP-1", description: "BOE 0x0BCA", make: "BOE", model: "0x0BCA", width: 2880, height: 1800, refreshRate: 120.0, x: 0, y: 0, scale: 1.5, transform: 0, disabled: false, vrr: true,
      availableModes: ["2880x1800@120.00Hz", "2880x1800@60.00Hz", "1920x1200@60.00Hz", "2880x1800@120.00Hz", "1280x800@59.91Hz"] },
    { id: 1, name: "HDMI-A-1", description: "Dell Inc. DELL U2720Q", width: 3840, height: 2160, refreshRate: 59.997, x: 1920, y: 0, scale: 2, transform: 1, disabled: false, vrr: false,
      availableModes: ["3840x2160@60.00Hz", "2560x1440@59.95Hz"] }
]);

test("a screen named Unknown-N means the graphics driver did not load", () => {
    assert.strictEqual(DP.noDriver([{ name: "Unknown-1" }]), true);
    assert.strictEqual(DP.noDriver([{ name: "DP-1" }, { name: "HDMI-A-1" }]), false);
    assert.strictEqual(DP.noDriver([]), false);
});
test("parseMonitors reads monitors with their modes, biggest and fastest first", () => {
    assert.ok(!DP.__error, "Displays.js did not load: " + DP.__error);
    const m = DP.parseMonitors(monitorsJson);
    assert.strictEqual(m.length, 2);
    assert.strictEqual(m[0].name, "eDP-1");
    assert.strictEqual(m[0].mode, "2880x1800@120.00");
    assert.deepStrictEqual(plain(m[0].modes), ["2880x1800@120.00", "2880x1800@60.00", "1920x1200@60.00", "1280x800@59.91"]);
    assert.strictEqual(m[1].mode, "3840x2160@60.00");
    assert.strictEqual(m[1].transform, 1);
    assert.deepStrictEqual(plain(DP.parseMonitors("oops")), []);
});

test("monitorLine writes a Hyprland monitor rule", () => {
    const m = DP.parseMonitors(monitorsJson);
    assert.strictEqual(DP.monitorLine(m[0]), "eDP-1,2880x1800@120.00,0x0,1.5,vrr,1");
    assert.strictEqual(DP.monitorLine(m[1]), "HDMI-A-1,3840x2160@60.00,1920x0,2,transform,1");
    assert.strictEqual(DP.monitorLine(Object.assign({}, m[1], { disabled: true })), "HDMI-A-1,disable");
    assert.strictEqual(DP.monitorLine(Object.assign({}, m[1], { position: "auto" })), "HDMI-A-1,3840x2160@60.00,auto,2,transform,1");
});

test("scalesFor offers only scales that divide the mode evenly", () => {
    assert.deepStrictEqual(plain(DP.scalesFor("2880x1800@120.00")), [1, 1.25, 1.5, 1.6, 2, 2.5, 3]);
    assert.deepStrictEqual(plain(DP.scalesFor("1920x1080@60.00")), [1, 1.25, 1.5, 1.6, 2, 2.5, 3]);
    assert.deepStrictEqual(plain(DP.scalesFor("2560x1440@59.95")), [1, 1.25, 1.6, 2, 2.5]);
});

test("configText is a sourceable file with one rule per monitor", () => {
    const t = DP.configText(DP.parseMonitors(monitorsJson));
    assert.ok(t.startsWith("# Written by SxMshell"));
    assert.ok(t.indexOf("\nmonitor = eDP-1,2880x1800@120.00,0x0,1.5,vrr,1\n") > 0);
    assert.ok(t.trimEnd().endsWith("monitor = HDMI-A-1,3840x2160@60.00,1920x0,2,transform,1"));
});

test("arrangement scales monitor boxes into a frame, logical sizes", () => {
    const a = DP.arrangement(DP.parseMonitors(monitorsJson), 300, 100);
    // eDP-1 is 1920x1200 logical at 0,0; HDMI is rotated: 1080x1920 at 1920,0
    assert.strictEqual(a.length, 2);
    assert.ok(Math.abs(a[0].w / a[0].h - 1920 / 1200) < 1e-9);
    assert.ok(Math.abs(a[1].w / a[1].h - 1080 / 1920) < 1e-9);
    assert.ok(a[1].x > a[0].x + a[0].w - 1e-9);
    assert.ok(Math.max(...a.map(b => b.x + b.w)) <= 300 + 1e-9 && Math.max(...a.map(b => b.y + b.h)) <= 100 + 1e-9);
});

// ---- Standalone OSD placement ----------------------------------------------
{
    const base = { island: true, topbar: true, barEnabled: true, barPosition: "top", dock: true, dockPosition: "bottom", dockThickness: 70 };
    test("islandShown: island, top bar on top", () => assert.strictEqual(L.islandShown(base), true));
    test("islandShown: no island in the layout", () => assert.strictEqual(L.islandShown(Object.assign({}, base, { island: false })), false));
    test("islandShown: bar at the bottom", () => assert.strictEqual(L.islandShown(Object.assign({}, base, { barPosition: "bottom" })), false));
    test("islandShown: bar off", () => assert.strictEqual(L.islandShown(Object.assign({}, base, { barEnabled: false })), false));
    test("osdPlacement: none while the island shows it", () => assert.strictEqual(L.osdPlacement(base), null));
    test("osdPlacement: over a bottom dock", () => assert.deepStrictEqual(plain(L.osdPlacement(Object.assign({}, base, { island: false }))), { edge: "bottom", margin: 118 }));
    test("osdPlacement: no dock", () => assert.deepStrictEqual(plain(L.osdPlacement(Object.assign({}, base, { island: false, dock: false }))), { edge: "bottom", margin: 48 }));
    test("osdPlacement: side dock does not lift it", () => assert.deepStrictEqual(plain(L.osdPlacement(Object.assign({}, base, { island: false, dockPosition: "left" }))), { edge: "bottom", margin: 48 }));
}

// ---- Focus (core/Focus.js) ------------------------------------------------
const F = tryLoad("core/Focus.js");
test("Focus.js loads", () => assert.ok(!F.__error, F.__error));
test("Focus.remaining: whole seconds left, rounded up", () => {
    assert.strictEqual(F.remaining(10000, 8500), 2);
    assert.strictEqual(F.remaining(10000, 10000), 0);
    assert.strictEqual(F.remaining(10000, 12000), 0);
});
test("Focus.format: m:ss, then h:mm:ss", () => {
    assert.strictEqual(F.format(0), "0:00");
    assert.strictEqual(F.format(65), "1:05");
    assert.strictEqual(F.format(25 * 60), "25:00");
    assert.strictEqual(F.format(3600 + 2 * 60 + 3), "1:02:03");
});
test("Focus.clampMinutes: 5 to 240, whole minutes", () => {
    assert.strictEqual(F.clampMinutes(25), 25);
    assert.strictEqual(F.clampMinutes(1), 5);
    assert.strictEqual(F.clampMinutes(500), 240);
    assert.strictEqual(F.clampMinutes(12.6), 13);
    assert.strictEqual(F.clampMinutes("x"), 25);
});

// ---- Privacy (core/Privacy.js) --------------------------------------------
const PV = tryLoad("core/Privacy.js");
test("Privacy.js loads", () => assert.ok(!PV.__error, PV.__error));
{
    const node = (o) => Object.assign({ isStream: false, isSink: false, audio: true, name: "", props: {} }, o);
    const nodes = [
        node({ name: "alsa_input.pci", props: { "media.class": "Audio/Source" } }),
        node({ isStream: true, isSink: true, name: "Firefox", props: { "media.class": "Stream/Output/Audio", "application.name": "Firefox" } }),
        node({ isStream: true, name: "Discord", props: { "media.class": "Stream/Input/Audio", "application.name": "Discord" } }),
        node({ isStream: true, name: "Discord", props: { "media.class": "Stream/Input/Audio", "application.name": "Discord" } }),
        node({ isStream: true, name: "pavucontrol", props: { "media.class": "Stream/Input/Audio", "application.name": "pavucontrol", "media.name": "Peak detect" } }),
        node({ isStream: true, name: "cava", props: { "media.class": "Stream/Input/Audio", "application.name": "cava", "stream.monitor": "true" } }),
        node({ isStream: true, name: "obs", props: { "media.class": "Stream/Input/Audio", "application.process.binary": "obs" } }),
    ];
    test("Privacy.micApps: recording streams, named once, meters left out", () => assert.deepStrictEqual(plain(PV.micApps(nodes)), ["Discord", "obs"]));
    test("Privacy.micApps: nothing recording", () => assert.deepStrictEqual(plain(PV.micApps(nodes.slice(0, 2))), []));
    test("Privacy.screenShare: an xdph stream means sharing", () => {
        assert.strictEqual(PV.screenShare(nodes), false);
        assert.strictEqual(PV.screenShare(nodes.concat([node({ isStream: true, audio: false, name: "xdph-streaming-94", props: { "media.class": "Video/Source" } })])), true);
    });
    test("Privacy.cameraApps: PipeWire video capture streams, not screen sharing", () => {
        const video = [
            node({ isStream: true, audio: false, name: "zoom", props: { "media.class": "Stream/Input/Video", "application.name": "Zoom" } }),
            node({ isStream: true, audio: false, name: "zoom", props: { "media.class": "Stream/Input/Video", "application.name": "Zoom" } }),
            node({ isStream: true, audio: false, name: "xdph-streaming-94", props: { "media.class": "Stream/Input/Video" } }),
            node({ isStream: false, audio: false, name: "v4l2_input.usb", props: { "media.class": "Video/Source" } }),
        ];
        assert.deepStrictEqual(plain(PV.cameraApps(nodes.concat(video))), ["Zoom"]);
        assert.deepStrictEqual(plain(PV.cameraApps(nodes)), []);
    });
}
test("Privacy.parseCamera: process names, once each", () => {
    assert.deepStrictEqual(plain(PV.parseCamera("firefox\nfirefox\nzoom\n\n")), ["firefox", "zoom"]);
    assert.deepStrictEqual(plain(PV.parseCamera("")), []);
});
test("Privacy.summary: what is on and who is using it", () => {
    assert.strictEqual(PV.summary({ mic: ["Discord"], camera: [], screen: false }), "Microphone: Discord");
    assert.strictEqual(PV.summary({ mic: ["Discord", "obs"], camera: ["firefox"], screen: true }), "Microphone: Discord, obs\nCamera: firefox\nScreen shared");
    assert.strictEqual(PV.summary({ mic: [], camera: [], screen: false }), "");
});

// ---- Per-screen layouts ------------------------------------------------------
test("screenLayoutId: the screen's own layout when it is known", () => {
    const known = ["catisland", "minimal", "frame"];
    assert.strictEqual(L.screenLayoutId({ "HDMI-A-1": "minimal" }, "HDMI-A-1", "catisland", known), "minimal");
    assert.strictEqual(L.screenLayoutId({ "HDMI-A-1": "minimal" }, "eDP-1", "catisland", known), "catisland");
    assert.strictEqual(L.screenLayoutId({ "HDMI-A-1": "nope" }, "HDMI-A-1", "catisland", known), "catisland");
    assert.strictEqual(L.screenLayoutId(null, "HDMI-A-1", "frame", known), "frame");
    assert.strictEqual(L.screenLayoutId({ "HDMI-A-1": "" }, "HDMI-A-1", "frame", known), "frame");
});

// ---- Translations (core/I18n.js + i18n/*.json) ------------------------------
const I18N = tryLoad("core/I18n.js");
test("I18n.js loads", () => assert.ok(!I18N.__error, I18N.__error));
test("I18n.pickLanguage: setting wins, auto follows LANG", () => {
    assert.strictEqual(I18N.pickLanguage("tr", "en_US.UTF-8", ["en", "tr"]), "tr");
    assert.strictEqual(I18N.pickLanguage("en", "tr_TR.UTF-8", ["en", "tr"]), "en");
    assert.strictEqual(I18N.pickLanguage("auto", "tr_TR.UTF-8", ["en", "tr"]), "tr");
    assert.strictEqual(I18N.pickLanguage("auto", "de_DE.UTF-8", ["en", "tr"]), "en");
    assert.strictEqual(I18N.pickLanguage("auto", "", ["en", "tr"]), "en");
    assert.strictEqual(I18N.pickLanguage("xx", "tr_TR.UTF-8", ["en", "tr"]), "en");
});
test("I18n.translate: table entry, else the English, then %1 %2", () => {
    const t = { "Settings": "Ayarlar", "Going back in %1 s": "%1 sn içinde geri alınıyor" };
    assert.strictEqual(I18N.translate(t, "Settings"), "Ayarlar");
    assert.strictEqual(I18N.translate(t, "Nope"), "Nope");
    assert.strictEqual(I18N.translate(t, "Going back in %1 s", [12]), "12 sn içinde geri alınıyor");
    assert.strictEqual(I18N.translate(null, "%1 of %2", [1, 3]), "1 of 3");
});
test("I18n.problems: empty values and placeholders that do not match", () => {
    assert.deepStrictEqual(plain(I18N.problems({ "A %1": "B %1", "C": "", "D %1": "E" })), ["empty: C", "placeholders: D %1"]);
});
test("i18n/tr.json: parses and has no problems", () => {
    const t = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "i18n", "tr.json"), "utf8"));
    assert.ok(Object.keys(t).length > 200, "only " + Object.keys(t).length + " entries");
    assert.deepStrictEqual(plain(I18N.problems(t)), []);
});

test("i18n/tr.json: every I18n.t(\"...\") string in the shell has a Turkish entry", () => {
    const root = path.join(__dirname, "..");
    const t = JSON.parse(fs.readFileSync(path.join(root, "i18n", "tr.json"), "utf8"));
    // Names, units, paths and samples that read the same in Turkish.
    const same = new Set(["cpu", "gpu", "Bluetooth", "100%", "paru", "yay", "satty", "swappy", "SxMlock", "SxMshell", "Linux", "Hyprland",
        "0°", "90°", "180°", "270°", "#dc143c", "pywal / wallust", "°C, km/h", "°F, mph",
        "~/.config/hypr/sxmshell-monitors.conf", "~/.cache/wal/colors.json", "~/schemes/gruvbox-dark.yaml"]);
    const missing = [];
    const walk = dir => {
        for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
            if (e.name.startsWith(".") || e.name === "tests" || e.name === "node_modules") continue;
            const f = path.join(dir, e.name);
            if (e.isDirectory()) { walk(f); continue; }
            if (!/\.(qml|js)$/.test(e.name)) continue;
            const re = /I18n\.t\("((?:[^"\\]|\\.)*)"/g;
            const text = fs.readFileSync(f, "utf8");
            let m;
            while ((m = re.exec(text))) {
                const k = JSON.parse('"' + m[1] + '"');
                if (!(k in t) && !same.has(k)) missing.push(path.relative(root, f) + ": " + k);
            }
        }
    };
    walk(root);
    assert.deepStrictEqual(missing, []);
});

// ---- SxMcellar (core/Cellar.js) --------------------------------------------
const CJ = tryLoad("core/Cellar.js");
test("Cellar.js loads", () => assert.ok(!CJ.__error, CJ.__error));
test("Cellar.parseOutput: steps, then the last other line is the result", () => {
    const r = CJ.parseOutput('{"step":"Making the Windows folder"}\nnoise\n{"step":"Ready","progress":1}\n{"ok":true,"cellar":"fl"}\n');
    assert.deepStrictEqual(plain(r.steps.map(s => s.step)), ["Making the Windows folder", "Ready"]);
    assert.deepStrictEqual(plain(r.result), { ok: true, cellar: "fl" });
    assert.strictEqual(CJ.parseOutput('{"step":"x","error":"Wine is not installed"}').result.error, "Wine is not installed");
    assert.strictEqual(CJ.parseOutput("").result.error, "No answer from sxm-cellar");
});
test("Cellar.bytes: B, KB, MB with one decimal below 100", () => {
    assert.strictEqual(CJ.bytes(512), "512 B");
    assert.strictEqual(CJ.bytes(1536), "1.5 KB");
    assert.strictEqual(CJ.bytes(200 * 1024 * 1024), "200 MB");
});
test("Cellar.show/editText: numbers with hex, lines joined", () => {
    assert.strictEqual(CJ.show("REG_DWORD", 512), "512  (0x200)");
    assert.strictEqual(CJ.show("REG_MULTI_SZ", ["a", "b"]), "a · b");
    assert.strictEqual(CJ.editText("REG_MULTI_SZ", ["a", "b"]), "a\nb");
    assert.strictEqual(CJ.show("REG_SZ", null), "");
    assert.strictEqual(CJ.typeLabel("REG_QWORD"), "Number (64-bit)");
    assert.strictEqual(CJ.typeLabel("REG_LINK"), "REG_LINK");
});
test("Cellar.parseInput: numbers, hex, limits, lines and binary", () => {
    assert.deepStrictEqual(plain(CJ.parseInput("REG_DWORD", " 0x1F ")), { data: 31 });
    assert.deepStrictEqual(plain(CJ.parseInput("REG_DWORD", "42")), { data: 42 });
    assert.ok(CJ.parseInput("REG_DWORD", "lots").error);
    assert.ok(CJ.parseInput("REG_DWORD", "-1").error);
    assert.strictEqual(CJ.parseInput("REG_DWORD", "4294967296").error, "Too big for a 32-bit number");
    assert.deepStrictEqual(plain(CJ.parseInput("REG_QWORD", "4294967296")), { data: 4294967296 });
    assert.deepStrictEqual(plain(CJ.parseInput("REG_MULTI_SZ", "a\nb")), { data: ["a", "b"] });
    assert.deepStrictEqual(plain(CJ.parseInput("REG_BINARY", "0A,ff 3c")), { data: "0a ff 3c" });
    assert.ok(CJ.parseInput("REG_BINARY", "abc").error);
    assert.ok(CJ.parseInput("REG_BINARY", "zz").error);
    assert.deepStrictEqual(plain(CJ.parseInput("REG_SZ", "C:\\x")), { data: "C:\\x" });
});
test("Cellar.crumbs/parent/join: the path bar", () => {
    assert.deepStrictEqual(plain(CJ.crumbs("HKEY_CURRENT_USER\\Software\\Wine")), [
        { name: "HKCU", key: "HKEY_CURRENT_USER" },
        { name: "Software", key: "HKEY_CURRENT_USER\\Software" },
        { name: "Wine", key: "HKEY_CURRENT_USER\\Software\\Wine" }]);
    assert.deepStrictEqual(plain(CJ.crumbs("")), []);
    assert.strictEqual(CJ.parent("HKEY_CURRENT_USER\\Software"), "HKEY_CURRENT_USER");
    assert.strictEqual(CJ.parent("HKEY_CURRENT_USER"), "");
    assert.strictEqual(CJ.join("", "HKEY_USERS"), "HKEY_USERS");
    assert.strictEqual(CJ.join("HKEY_USERS", ".DEFAULT"), "HKEY_USERS\\.DEFAULT");
});
test("Cellar.filterPrograms: hidden only when asked, search name, publisher and file", () => {
    const list = [{ name: "FL Studio 2025", publisher: "Image-Line", exe: "/p/drive_c/FL64.exe" },
                  { name: "Uninstall", exe: "/p/uninstall.exe", hidden: true }];
    assert.strictEqual(CJ.filterPrograms(list, "", false).length, 1);
    assert.strictEqual(CJ.filterPrograms(list, "", true).length, 2);
    assert.strictEqual(CJ.filterPrograms(list, "image", false).length, 1);
    assert.strictEqual(CJ.filterPrograms(list, "fl64", false).length, 1);
    assert.strictEqual(CJ.filterPrograms(list, "drive_c", false).length, 0);
});
test("Cellar.envFromText/envToText: NAME=value lines, bad ones reported", () => {
    const r = CJ.envFromText("B = two\n# note\nA=1\nnot a pair\n\n");
    assert.deepStrictEqual(plain(r), { env: { B: "two", A: "1" }, bad: ["not a pair"] });
    assert.strictEqual(CJ.envToText(r.env), "A=1\nB=two");
});
test("Cellar.winverLabel, dpiForScale, diffParts", () => {
    assert.strictEqual(CJ.winverLabel("win10"), "Windows 10");
    assert.strictEqual(CJ.winverLabel("win2k"), "win2k");
    assert.strictEqual(CJ.dpiForScale(1), 96);
    assert.strictEqual(CJ.dpiForScale(1.25), 120);
    assert.strictEqual(CJ.dpiForScale(2), 192);
    assert.strictEqual(CJ.dpiForScale(9), 288);
    assert.strictEqual(CJ.dpiForScale(undefined), 96);
    assert.deepStrictEqual(plain(CJ.diffParts({ "key-added": 1, changed: 2, removed: 1, "key-removed": 1 })),
        [{ text: "%1 new keys", n: 1 }, { text: "%1 changed", n: 2 }, { text: "%1 removed", n: 2 }]);
    assert.deepStrictEqual(plain(CJ.diffParts(null)), []);
});
test("Cellar.color: its own colour, else the same one every time from its id", () => {
    assert.strictEqual(CJ.color({ id: "x", color: "#123456" }), "#123456");
    assert.strictEqual(CJ.color({ id: "fl-studio" }), CJ.color({ id: "fl-studio", color: "red" }));
    assert.ok(/^#[0-9a-f]{6}$/.test(CJ.color(null)));
});
test("Cellar.isFl, labelParts, whyLabel", () => {
    assert.strictEqual(CJ.isFl({ exe: "/x/Image-Line/FL Studio 2025/FL64.exe" }), true);
    assert.strictEqual(CJ.isFl({ exe: "/x/FL.exe" }), true);
    assert.strictEqual(CJ.isFl({ exe: "/x/FLEngine.exe" }), false);
    assert.deepStrictEqual(plain(CJ.labelParts("Before flstudio_win64.exe")), { text: "Before %1", args: ["flstudio_win64.exe"] });
    assert.deepStrictEqual(plain(CJ.labelParts("Before editing")), { text: "Before editing", args: [] });
    assert.deepStrictEqual(plain(CJ.labelParts("Waiting for FL64.exe to close")), { text: "Waiting for %1 to close", args: ["FL64.exe"] });
    assert.deepStrictEqual(plain(CJ.labelParts("Installing corefonts")), { text: "Installing %1", args: ["corefonts"] });
    assert.deepStrictEqual(plain(CJ.labelParts("My label")), { text: "My label", args: [] });
    assert.strictEqual(CJ.whyLabel("vendor"), "Its maker's settings");
    assert.strictEqual(CJ.whyLabel("other"), "other");
});

// ---- Widgets (core/Widgets.js) ----------------------------------------------
const WG = tryLoad("core/Widgets.js");
test("Widgets.js loads", () => assert.ok(!WG.__error, WG.__error));
{
    const good = { id: "org.example.notes", name: "Notes", version: "1.2.0", entry: "Notes.qml", sxmshell: ">=0.1.0", permissions: ["filesystem-read"],
        size: { defaultWidth: 300, defaultHeight: 200 }, settings: [{ key: "text", type: "string", default: "hi" }, { key: "size", type: "number", default: 14 }] };
    test("Widgets.validate: a good manifest", () => assert.deepStrictEqual(plain(WG.validate(good)), []));
    test("Widgets.validate: what is wrong, in words", () => {
        const bad = { id: "Bad Id", name: "", version: "1", entry: "../../evil.qml", sxmshell: ">=9.0.0", permissions: ["root"], settings: [{ key: "x", type: "blob" }] };
        assert.deepStrictEqual(plain(WG.validate(bad, "0.1.0")), [
            "id must look like org.example.name",
            "name is missing",
            "version must be x.y.z",
            "entry must be a .qml file inside the widget folder",
            "needs SxMshell >=9.0.0",
            "unknown permission: root",
            "setting x: unknown type blob",
            "setting x: no default"
        ]);
    });
    test("Widgets.satisfies: >=, <, and both", () => {
        assert.strictEqual(WG.satisfies("0.1.0", ">=0.1.0"), true);
        assert.strictEqual(WG.satisfies("0.1.0", ">=0.2.0"), false);
        assert.strictEqual(WG.satisfies("0.2.5", ">=0.1.0 <0.3.0"), true);
        assert.strictEqual(WG.satisfies("0.3.0", ">=0.1.0 <0.3.0"), false);
        assert.strictEqual(WG.satisfies("1.10.0", ">=1.9.0"), true);
        assert.strictEqual(WG.satisfies("1.0.0", ""), true);
    });
    test("Widgets.approvalKey: id, version and permissions", () => assert.strictEqual(WG.approvalKey(good), "org.example.notes@1.2.0:filesystem-read"));
    test("Widgets.mayRun: built-in always, others only with a matching approval", () => {
        assert.strictEqual(WG.mayRun(good, true, {}), true);
        assert.strictEqual(WG.mayRun(good, false, {}), false);
        assert.strictEqual(WG.mayRun(good, false, { "org.example.notes": "org.example.notes@1.2.0:filesystem-read" }), true);
        // A new version, or new permissions, asks again.
        assert.strictEqual(WG.mayRun(Object.assign({}, good, { version: "1.3.0" }), false, { "org.example.notes": "org.example.notes@1.2.0:filesystem-read" }), false);
        assert.strictEqual(WG.mayRun(Object.assign({}, good, { permissions: ["filesystem-read", "exec"] }), false, { "org.example.notes": "org.example.notes@1.2.0:filesystem-read" }), false);
    });
    test("Widgets.settingsFor: defaults, then the instance's own", () => assert.deepStrictEqual(plain(WG.settingsFor(good, { size: 18, stray: 1 })), { text: "hi", size: 18 }));
    test("Widgets.newInstance: next free id, default size, first free spot on the right", () => {
        const a = WG.newInstance(good, [], "DP-1", 1920, 1080);
        assert.deepStrictEqual(plain(a), { id: "w1", widget: "org.example.notes", screen: "DP-1", x: 1568, y: 96, width: 304, height: 200, settings: {} });
        const b = WG.newInstance(good, [a, { id: "w3", screen: "HDMI-A-1", x: 1568, y: 312, width: 304, height: 200 }], "DP-1", 1920, 1080);
        assert.strictEqual(b.id, "w4");
        // Below the first, the other screen's widget does not count.
        assert.deepStrictEqual([b.x, b.y], [1568, 312]);
    });
    test("Widgets: a manifest can start new instances bare; a bad style is an error", () => {
        const bare = Object.assign({}, good, { style: "bare" });
        assert.deepStrictEqual(plain(WG.validate(bare)), []);
        assert.strictEqual(WG.newInstance(bare, [], "DP-1", 1920, 1080).style, "bare");
        assert.strictEqual(WG.newInstance(Object.assign({}, good, { style: "card" }), [], "DP-1", 1920, 1080).style, undefined);
        assert.deepStrictEqual(plain(WG.validate(Object.assign({}, good, { style: "neon" }))), ["style must be card, glass or bare"]);
    });
    test("Widgets.freeSpot: next column when the right one is full", () => {
        const taken = [0, 1, 2, 3].map(i => ({ x: 1568, y: 96 + 216 * i, width: 304, height: 200 }));
        assert.deepStrictEqual(plain(WG.freeSpot(taken, 304, 200, 1920, 1080)), { x: 1248, y: 96 });
    });
    test("Widgets.place: snapped to 8 px and kept on screen", () => {
        assert.deepStrictEqual(plain(WG.place({ x: 13, y: -40, width: 300, height: 200 }, 1920, 1080)), { x: 16, y: 0, width: 304, height: 200 });
        assert.deepStrictEqual(plain(WG.place({ x: 1800, y: 1000, width: 300, height: 200 }, 1920, 1080)), { x: 1616, y: 880, width: 304, height: 200 });
        assert.deepStrictEqual(plain(WG.place({ x: 0, y: 0, width: 10, height: 10 }, 1920, 1080)), { x: 0, y: 0, width: 80, height: 80 });
    });
    test("Widgets.parseCatalog: manifests from the scan, folder and origin attached", () => {
        const out = "#dir /shell/modules/widgets/clock builtin\n" + JSON.stringify({ id: "org.sxmshell.clock", name: "Clock", version: "0.1.0", entry: "Clock.qml", sxmshell: ">=0.1.0" }) +
            "\n#dir /home/u/.local/share/sxmshell/widgets/x user\n{ broken\n";
        const c = plain(WG.parseCatalog(out, "0.1.0"));
        assert.strictEqual(c.length, 2);
        assert.deepStrictEqual([c[0].id, c[0].builtIn, c[0].dir, c[0].errors], ["org.sxmshell.clock", true, "/shell/modules/widgets/clock", []]);
        assert.deepStrictEqual([c[1].id, c[1].builtIn, c[1].errors], ["", false, ["manifest.json is not valid JSON"]]);
    });
}

test("Widgets.parseCatalog: a third-party widget cannot take a built-in id", () => {
    const m = JSON.stringify({ id: "org.sxmshell.clock", name: "Clock", version: "0.1.0", entry: "Clock.qml", sxmshell: ">=0.1.0" });
    const c = plain(WG.parseCatalog("#dir /shell/clock builtin\n" + m + "\n#dir /home/u/w/fake user\n" + m + "\n", "0.1.0"));
    assert.deepStrictEqual(c[0].errors, []);
    assert.deepStrictEqual(c[1].errors, ["id org.sxmshell.clock is already used by another widget"]);
});

// Widget card styles: card, glass or bare, with an opacity.
test("Widgets.styleOf: defaults and bad values", () => {
    assert.deepStrictEqual(plain(WG.styleOf({})), { style: "card", opacity: 1 });
    assert.deepStrictEqual(plain(WG.styleOf({ style: "glass", opacity: 0.5 })), { style: "glass", opacity: 0.5 });
    assert.deepStrictEqual(plain(WG.styleOf({ style: "neon", opacity: 7 })), { style: "card", opacity: 1 });
    assert.deepStrictEqual(plain(WG.styleOf({ style: "bare", opacity: 0 })), { style: "bare", opacity: 0.2 });
});
test("Widgets.chrome: what each style draws", () => {
    assert.deepStrictEqual(plain(WG.chrome({ style: "card", opacity: 1 })), { fill: 0.86, border: 0.08, highlight: 0, blur: false });
    assert.deepStrictEqual(plain(WG.chrome({ style: "glass", opacity: 1 })), { fill: 0.42, border: 0.1, highlight: 0.16, blur: true });
    assert.deepStrictEqual(plain(WG.chrome({ style: "bare", opacity: 1 })), { fill: 0, border: 0, highlight: 0, blur: false });
    assert.strictEqual(WG.chrome({ style: "card", opacity: 0.5 }).fill, 0.43);
});

// cava, for the visualizer widget.
const CV = tryLoad("core/Cava.js");
test("Cava.config: raw ascii output for n bars", () => {
    const c = CV.config(24, 30);
    for (const line of ["bars = 24", "framerate = 30", "method = raw", "raw_target = /dev/stdout", "data_format = ascii", "ascii_max_range = 100", "bar_delimiter = 59"])
        assert.ok(c.indexOf(line) >= 0, line);
});
test("Cava.config: bars and framerate kept in range", () => {
    assert.ok(CV.config(1000, 500).indexOf("bars = 128") >= 0);
    assert.ok(CV.config(1000, 500).indexOf("framerate = 60") >= 0);
    assert.ok(CV.config(0, 0).indexOf("bars = 4") >= 0);
});
test("Cava.input: the default output's monitor through pulse, or PipeWire's own pick", () => {
    assert.deepStrictEqual({ ...CV.input("pulse", "alsa_output.pci-0000_2b_00.1.hdmi-stereo-extra1") }, { method: "pulse", source: "alsa_output.pci-0000_2b_00.1.hdmi-stereo-extra1.monitor" });
    assert.deepStrictEqual({ ...CV.input("pulse", "") }, { method: "pulse", source: "auto" });
    assert.deepStrictEqual({ ...CV.input("pipewire", "x") }, { method: "pipewire", source: "auto" });
    // A device name never breaks out of its config line.
    assert.strictEqual(CV.input("pulse", "a\nmethod = fifo").source, "amethodfifo.monitor");
    assert.strictEqual(CV.nextInput("pulse"), "pipewire");
    assert.strictEqual(CV.nextInput("pipewire"), "pulse");
    const c = CV.config(48, 30, CV.input("pulse", "hdmi"));
    assert.ok(c.indexOf("method = pulse\nsource = hdmi.monitor") >= 0, c);
    assert.ok(CV.config(48, 30).indexOf("method = pipewire\nsource = auto") >= 0);
});
test("Cava.parseFrame: a line of levels to 0..1", () => {
    assert.deepStrictEqual(plain(CV.parseFrame("0;50;100;", 3)), [0, 0.5, 1]);
    assert.deepStrictEqual(plain(CV.parseFrame("20;", 3)), [0.2, 0, 0]);
    assert.deepStrictEqual(plain(CV.parseFrame("x;300;", 2)), [0, 1]);
});
test("Cava.silent: all bars at rest", () => {
    assert.strictEqual(CV.silent([0, 0.01, 0]), true);
    assert.strictEqual(CV.silent([0, 0.3]), false);
});

test("Cava.heldCount: a frame that does not move counts, music and rest do not", () => {
    const a = [0.5, 0.3, 0.8];
    assert.strictEqual(CV.heldCount([], a, 0), 0);
    assert.strictEqual(CV.heldCount(a, [0.5, 0.31, 0.8], 3), 4);
    assert.strictEqual(CV.heldCount(a, [0.5, 0.4, 0.8], 9), 0);
    assert.strictEqual(CV.heldCount([0, 0, 0], [0, 0, 0], 20), 0);
    let held = 0;
    for (let i = 0; i < CV.STUCK_FRAMES; i++)
        held = CV.heldCount(a, a, held);
    assert.strictEqual(CV.stuck(held), true);
    assert.strictEqual(CV.stuck(CV.STUCK_FRAMES - 1), false);
});

test("Cava.decay: bars fall and reach exactly 0", () => {
    let l = [1, 0.5, 0.02];
    l = CV.decay(l, 0.5);
    assert.deepStrictEqual(plain(l), [0.5, 0.25, 0]);
    for (let i = 0; i < 40; i++)
        l = CV.decay(l, 0.78);
    assert.ok(CV.silent(l));
    assert.deepStrictEqual(plain(l), [0, 0, 0]);
    assert.strictEqual(CV.frameDelta([0, 0.5], [0.25, 0.5]), 0.25);
});

test("Cava.config: smoothing picks cava's noise reduction", () => {
    const c = (s) => CV.config(48, 30, CV.input("pulse", "x"), s);
    assert.ok(c().includes("noise_reduction = 77"));
    assert.ok(c("fast").includes("noise_reduction = 55"));
    assert.ok(c("silky").includes("noise_reduction = 88"));
    assert.ok(c("0; rm").includes("noise_reduction = 77"));
});

test("Cava.barHue/gradientAt: colours along the bars", () => {
    assert.strictEqual(CV.barHue("theme", 3, 10), -1);
    assert.strictEqual(CV.barHue("rainbow", 0, 10), 0);
    assert.ok(Math.abs(CV.barHue("rainbow", 9, 10) - 300 / 360) < 1e-9);
    assert.strictEqual(CV.gradientAt(0, 5), 0);
    assert.strictEqual(CV.gradientAt(4, 5), 1);
    assert.strictEqual(CV.gradientAt(0, 1), 0);
});

test("Cava.resample: n bars from the service's 48", () => {
    assert.deepStrictEqual(plain(CV.resample([0, 1, 0.5, 0.5], 2)), [0.5, 0.5]);
    assert.deepStrictEqual(plain(CV.resample([0.2, 0.4], 4)), [0.2, 0.2, 0.4, 0.4]);
    assert.deepStrictEqual(plain(CV.resample([], 3)), [0, 0, 0]);
});

// Surface material: solid (the transparency slider as before) or glass.
const MAT = tryLoad("themes/Material.js");
test("Material.surfaces: solid follows the transparency slider", () => {
    const m = MAT.surfaces("solid", 0.12);
    assert.strictEqual(m.panel, 0.88);
    assert.strictEqual(m.popup, 0.94);
    assert.strictEqual(m.rim, 0);
    assert.strictEqual(m.highlight, 0);
    assert.strictEqual(m.glass, false);
});
test("Material.surfaces: glass is see-through with a rim and top light", () => {
    const m = MAT.surfaces("glass", 0.12);
    assert.strictEqual(m.glass, true);
    assert.strictEqual(m.panel, 0.56);
    assert.strictEqual(m.popup, 0.64);
    assert.strictEqual(m.rim, 0.12);
    assert.strictEqual(m.highlight, 0.14);
    assert.deepStrictEqual(plain(m.blur), { size: 10, passes: 3, vibrancy: 0.2, noise: 0.015 });
});
test("Material.surfaces: glass never drops under Hyprland's ignorealpha 0.3", () => {
    assert.strictEqual(MAT.surfaces("glass", 0.9).panel, 0.35);
    assert.strictEqual(MAT.surfaces("glass", 0.9).popup, 0.43);
});
test("Material.surfaces: unknown material is solid", () => {
    assert.strictEqual(MAT.surfaces("chrome", 0).glass, false);
    assert.strictEqual(MAT.surfaces(undefined, 0).panel, 1);
});

// Live wallpapers: a video folder and the Wallpaper Engine workshop.
const LW = tryLoad("core/LiveWallpaper.js");
const WS = "/home/sxm/.local/share/Steam/steamapps/workshop/content/431960";
test("LiveWallpaper.isVideo: by extension, any case", () => {
    for (const f of ["a.mp4", "b.WEBM", "c.mkv", "d.mov", "e.m4v"])
        assert.strictEqual(LW.isVideo(f), true, f);
    for (const f of ["a.jpg", "b.gif", "mp4", "c.mp4.txt"])
        assert.strictEqual(LW.isVideo(f), false, f);
});
test("LiveWallpaper.parseProject: a video item plays its file with mpvpaper", () => {
    const it = LW.parseProject('{"title":"Rain","type":"Video","file":"rain.mp4","preview":"preview.gif","contentrating":"Everyone"}', WS + "/2001");
    assert.deepStrictEqual(plain(it), { kind: "video", id: "2001", title: "Rain", path: WS + "/2001/rain.mp4", preview: WS + "/2001/preview.gif", dir: WS + "/2001", type: "video", supported: true, reason: "" });
});
test("LiveWallpaper.parseProject: scene and web go to linux-wallpaperengine", () => {
    const scene = LW.parseProject('{"title":"Koi","type":"scene","file":"scene.json","preview":"preview.jpg"}', WS + "/2002");
    assert.strictEqual(scene.kind, "we");
    assert.strictEqual(scene.path, WS + "/2002");
    assert.strictEqual(scene.supported, true);
    const web = LW.parseProject('{"title":"Clock","type":"web","file":"index.html"}', WS + "/2003");
    assert.strictEqual(web.kind, "we");
    assert.strictEqual(web.preview, "");
});
test("LiveWallpaper.parseProject: applications and broken files are listed, not playable", () => {
    const app = LW.parseProject('{"title":"Game","type":"application","file":"x.exe"}', WS + "/2004");
    assert.strictEqual(app.supported, false);
    assert.strictEqual(app.reason, "Windows programs cannot run here");
    const bad = LW.parseProject("{nope", WS + "/2005");
    assert.strictEqual(bad.supported, false);
    assert.strictEqual(bad.title, "2005");
    assert.strictEqual(bad.reason, "project.json could not be read");
    const away = LW.parseProject('{"title":"Up","type":"video","file":"../../evil.mp4"}', WS + "/2006");
    assert.strictEqual(away.supported, false);
    assert.strictEqual(away.reason, "file is outside the item folder");
});
test("LiveWallpaper.parseCatalog: videos, workshop items and the players found", () => {
    const out = [
        "#have mpvpaper",
        "#video /home/sxm/Videos/Wallpapers/sea.webm",
        "#we " + WS + "/2002",
        '{"title":"Koi","type":"scene","preview":"preview.jpg"}',
        "#we " + WS + "/2004",
        '{"title":"Game",',
        '"type":"application"}',
        "#video /home/sxm/Videos/Wallpapers/notes.txt"
    ].join("\n");
    const c = LW.parseCatalog(out);
    assert.deepStrictEqual(plain(c.have), ["mpvpaper"]);
    assert.deepStrictEqual(plain(c.items.map(i => [i.kind, i.title, i.supported])), [["video", "sea", true], ["we", "Koi", true], ["we", "Game", false]]);
});
test("LiveWallpaper.command: mpvpaper for videos, looping and muted", () => {
    const v = { kind: "video", path: "/v/sea.webm", supported: true };
    assert.deepStrictEqual(plain(LW.command(v, "DP-1", { fps: 30, mute: true, pauseHidden: true })),
        ["mpvpaper", "-p", "-o", "no-audio loop-file=inf panscan=1.0 hwdec=auto", "DP-1", "/v/sea.webm"]);
    assert.deepStrictEqual(plain(LW.command(v, "", { mute: false, pauseHidden: false })),
        ["mpvpaper", "-o", "loop-file=inf panscan=1.0 hwdec=auto", "*", "/v/sea.webm"]);
});
test("LiveWallpaper.command: linux-wallpaperengine for scenes", () => {
    const s = { kind: "we", path: WS + "/2002", supported: true };
    assert.deepStrictEqual(plain(LW.command(s, "DP-1", { fps: 24, mute: true, pauseHidden: true })),
        ["linux-wallpaperengine", "--silent", "--fps", "24", "--screen-root", "DP-1", "--bg", WS + "/2002"]);
    assert.deepStrictEqual(plain(LW.command(s, "DP-1", { fps: 500, mute: false, pauseHidden: false })),
        ["linux-wallpaperengine", "--fps", "60", "--no-fullscreen-pause", "--screen-root", "DP-1", "--bg", WS + "/2002"]);
});
test("LiveWallpaper.command: nothing for what cannot play", () => {
    assert.deepStrictEqual(plain(LW.command({ kind: "we", path: "/x", supported: false }, "DP-1", {})), []);
});
test("LiveWallpaper.player: which program an item needs", () => {
    assert.strictEqual(LW.player({ kind: "video" }), "mpvpaper");
    assert.strictEqual(LW.player({ kind: "we" }), "linux-wallpaperengine");
});

test("LiveWallpaper.parseProject: a UTF-8 BOM is fine", () => {
    assert.strictEqual(LW.parseProject('\uFEFF{"title":"Koi","type":"scene"}', WS + "/2002").title, "Koi");
});

test("LiveWallpaper.command: one linux-wallpaperengine for several screens", () => {
    const s = { kind: "we", path: "/w/2002", supported: true };
    assert.deepStrictEqual(plain(LW.command(s, ["DP-1", "HDMI-A-1"], { fps: 30 })),
        ["linux-wallpaperengine", "--silent", "--fps", "30", "--screen-root", "DP-1", "--bg", "/w/2002", "--screen-root", "HDMI-A-1", "--bg", "/w/2002"]);
    const v = { kind: "video", path: "/v/sea.webm", supported: true };
    assert.strictEqual(LW.command(v, ["DP-1", "HDMI-A-1"], {})[4], "*");
});

// Lock screen widgets: built-in ones that say they suit the lock screen,
// in six slots around the clock.
test("Widgets.lockAllowed: built-in, sound and marked for the lock screen", () => {
    const m = { id: "org.sxmshell.clock", lockScreen: true };
    assert.strictEqual(WG.lockAllowed({ manifest: m, builtIn: true, errors: [] }), true);
    assert.strictEqual(WG.lockAllowed({ manifest: Object.assign({}, m, { lockScreen: false }), builtIn: true, errors: [] }), false);
    assert.strictEqual(WG.lockAllowed({ manifest: m, builtIn: true, errors: ["x"] }), false);
    // Third-party code never runs on the lock screen, approved or not.
    assert.strictEqual(WG.lockAllowed({ manifest: m, builtIn: false, errors: [] }), false);
    assert.strictEqual(WG.lockAllowed(null), false);
});
test("Widgets.newLockInstance: an id of its own and a known slot", () => {
    const a = WG.newLockInstance({ id: "org.sxmshell.weather" }, [{ id: "l2" }, { id: "w9" }], "bottom-left");
    assert.deepStrictEqual(plain(a), { id: "l3", widget: "org.sxmshell.weather", slot: "bottom-left", style: "glass", opacity: 1, settings: {} });
    assert.strictEqual(WG.newLockInstance({ id: "x.y.z" }, [], "middle").slot, "bottom-right");
});
test("Widgets.lockSlots: instances by slot, in order", () => {
    const list = [{ id: "l1", slot: "left" }, { id: "l2", slot: "bottom-right" }, { id: "l3", slot: "left" }, { id: "l4", slot: "nowhere" }];
    const s = WG.lockSlots(list);
    assert.deepStrictEqual(plain(WG.LOCK_SLOTS), ["top-left", "top-right", "left", "right", "bottom-left", "bottom-right"]);
    assert.deepStrictEqual(plain(s.left.map(i => i.id)), ["l1", "l3"]);
    assert.deepStrictEqual(plain(s["bottom-right"].map(i => i.id)), ["l2", "l4"]);
    assert.deepStrictEqual(plain(s["top-left"]), []);
});

// One rule for every settings form (desktop and lock screen).
test("Widgets.coerceSetting: numbers in range, enums from the list, booleans", () => {
    const n = { key: "bars", type: "number", min: 8, max: 48, default: 32 };
    assert.strictEqual(WG.coerceSetting(n, "100"), 48);
    assert.strictEqual(WG.coerceSetting(n, "3"), 8);
    assert.strictEqual(WG.coerceSetting(n, "20"), 20);
    assert.strictEqual(WG.coerceSetting(n, "abc"), undefined);
    const e = { key: "look", type: "enum", options: ["bars", "dots"], default: "bars" };
    assert.strictEqual(WG.coerceSetting(e, "dots"), "dots");
    assert.strictEqual(WG.coerceSetting(e, "neon"), undefined);
    assert.strictEqual(WG.coerceSetting({ type: "boolean" }, "false"), false);
    assert.strictEqual(WG.coerceSetting({ type: "boolean" }, 1), true);
    assert.strictEqual(WG.coerceSetting({ type: "string" }, 12), "12");
    assert.strictEqual(WG.coerceSetting({ type: "color" }, "#A1b2C3"), "#a1b2c3");
    assert.strictEqual(WG.coerceSetting({ type: "color" }, "red"), undefined);
});
test("Widgets.formFields: hidden ones only where they cannot be typed in place", () => {
    const m = { settings: [{ key: "title", type: "string" }, { key: "text", type: "string", hidden: true }] };
    assert.deepStrictEqual(plain(WG.formFields(m, false).map(f => f.key)), ["title"]);
    assert.deepStrictEqual(plain(WG.formFields(m, true).map(f => f.key)), ["title", "text"]);
    assert.deepStrictEqual(plain(WG.formFields(null, true)), []);
});

test("LiveWallpaper.thumbFor: one stable cache file per video", () => {
    const a = LW.thumbFor("/v/sea.webm", "/c");
    assert.match(a, /^\/c\/[0-9a-f]{16}\.jpg$/);
    assert.strictEqual(LW.thumbFor("/v/sea.webm", "/c"), a);
    assert.notStrictEqual(LW.thumbFor("/v/sea2.webm", "/c"), a);
    assert.notStrictEqual(LW.thumbFor("/v/Sea.webm", "/c"), a);
});
test("LiveWallpaper.withThumbs: videos without a preview get a thumbnail path, and a job to make it", () => {
    const items = [
        { kind: "video", path: "/v/sea.webm", preview: "" },
        { kind: "video", path: WS + "/2001/rain.mp4", preview: WS + "/2001/preview.gif" },
        { kind: "we", path: WS + "/2002", preview: "" }
    ];
    const r = LW.withThumbs(items, "/c");
    const t = LW.thumbFor("/v/sea.webm", "/c");
    // The preview stays empty until the thumbnail exists (applyThumbs).
    assert.deepStrictEqual(plain(r.items.map(i => [i.preview, i.thumb ?? ""])), [["", t], [WS + "/2001/preview.gif", ""], ["", ""]]);
    assert.deepStrictEqual(plain(r.jobs), ["/v/sea.webm", t]);
    assert.strictEqual(items[0].thumb, undefined, "input untouched");
});
test("LiveWallpaper.applyThumbs: thumbnails reported by live-thumbs.sh become previews", () => {
    const t = LW.thumbFor("/v/sea.webm", "/c");
    const items = LW.withThumbs([{ kind: "video", path: "/v/sea.webm", preview: "" }, { kind: "video", path: "/v/rain.mp4", preview: "" }], "/c").items;
    const out = "#thumb " + t + "\n#fail /v/rain.mp4\n";
    const r = LW.applyThumbs(items, out);
    assert.deepStrictEqual(plain(r.map(i => i.preview)), [t, ""]);
    assert.strictEqual(items[0].preview, "", "input untouched");
    assert.strictEqual(LW.applyThumbs(items, "#none\n"), items, "nothing new: same list");
});
test("LiveWallpaper.plan: one player for every screen when they all show the same item", () => {
    const v = { kind: "video", path: "/v/sea.webm", supported: true };
    assert.deepStrictEqual(plain(LW.plan(["DP-1", "HDMI-A-1"], v, {})), [{ slot: "all", outputs: ["DP-1", "HDMI-A-1"], item: v }]);
    assert.deepStrictEqual(plain(LW.plan(["DP-1"], {}, {})), []);
});
test("LiveWallpaper.plan: a screen with its own item gets its own player", () => {
    const v = { kind: "video", path: "/v/sea.webm", supported: true };
    const s = { kind: "we", path: WS + "/2002", supported: true };
    const jobs = plain(LW.plan(["DP-1", "DP-2", "HDMI-A-1"], v, { "HDMI-A-1": s, "DP-9": s }));
    assert.deepStrictEqual(jobs, [
        { slot: "DP-1", outputs: ["DP-1"], item: v },
        { slot: "DP-2", outputs: ["DP-2"], item: v },
        { slot: "HDMI-A-1", outputs: ["HDMI-A-1"], item: s }
    ]);
});
test("LiveWallpaper.plan: scenes share one player across screens; unplayable overrides fall back", () => {
    const s = { kind: "we", path: WS + "/2002", supported: true };
    const v = { kind: "video", path: "/v/sea.webm", supported: true };
    const bad = { kind: "we", path: WS + "/2004", supported: false };
    assert.deepStrictEqual(plain(LW.plan(["DP-1", "DP-2", "DP-3"], s, { "DP-3": v, "DP-2": bad })), [
        { slot: "DP-1+DP-2", outputs: ["DP-1", "DP-2"], item: s },
        { slot: "DP-3", outputs: ["DP-3"], item: v }
    ]);
    // Only overrides: the other screens keep the still picture.
    assert.deepStrictEqual(plain(LW.plan(["DP-1", "DP-2"], {}, { "DP-2": v })), [{ slot: "DP-2", outputs: ["DP-2"], item: v }]);
});
test("LiveWallpaper.playArgs: jobs joined for live-wallpaper.sh play", () => {
    const v = { kind: "video", path: "/v/sea.webm", supported: true };
    const s = { kind: "we", path: WS + "/2002", supported: true };
    const opts = { fps: 30, mute: true, pauseHidden: false };
    const args = plain(LW.playArgs([{ slot: "DP-1", outputs: ["DP-1"], item: v }, { slot: "all", outputs: ["DP-1", "DP-2"], item: s }], opts));
    assert.deepStrictEqual(args, ["DP-1"].concat(plain(LW.command(v, "DP-1", opts)), ["::", "all"], plain(LW.command(s, ["DP-1", "DP-2"], opts))));
    assert.deepStrictEqual(plain(LW.playArgs([], opts)), []);
});
test("LiveWallpaper.still: the picture that stands for an item (colors, battery)", () => {
    assert.strictEqual(LW.still({ kind: "we", preview: WS + "/2002/preview.jpg" }), WS + "/2002/preview.jpg");
    assert.strictEqual(LW.still({ kind: "video", preview: "" }), "");
    assert.strictEqual(LW.still(null), "");
});
test("LiveWallpaper.paused: only on battery, and only when asked", () => {
    assert.strictEqual(LW.paused(true, { pauseOnBattery: true }), true);
    assert.strictEqual(LW.paused(false, { pauseOnBattery: true }), false);
    assert.strictEqual(LW.paused(true, { pauseOnBattery: false }), false);
    assert.strictEqual(LW.paused(true, {}), false);
});
test("LiveWallpaper.paused: game mode stops the players unless turned off", () => {
    assert.strictEqual(LW.paused(false, {}, true), true);
    assert.strictEqual(LW.paused(false, { pauseInGameMode: true }, true), true);
    assert.strictEqual(LW.paused(false, { pauseInGameMode: false }, true), false);
    assert.strictEqual(LW.paused(false, { pauseInGameMode: true }, false), false);
});

test("Layouts.withVisualizer: added at the start of the right side when on", () => {
    const bar = { left: ["launcher"], center: ["clock"], right: ["tray", "battery"] };
    assert.deepStrictEqual(plain(L.withVisualizer(bar, "playing").right), ["visualizer", "tray", "battery"]);
    assert.deepStrictEqual(plain(L.withVisualizer(bar, "always").right), ["visualizer", "tray", "battery"]);
    assert.deepStrictEqual(plain(bar.right), ["tray", "battery"], "input untouched");
});
test("Layouts.withVisualizer: off, or already placed by the layout, leaves it alone", () => {
    const bar = { left: ["launcher"], center: ["clock"], right: ["tray"] };
    assert.strictEqual(L.withVisualizer(bar, "off"), bar);
    const placed = { left: ["visualizer"], center: [], right: ["tray"] };
    assert.strictEqual(L.withVisualizer(placed, "playing"), placed);
    // Next to the media section when the layout has one.
    const media = { left: [], center: ["media", "clock"], right: ["tray"] };
    assert.deepStrictEqual(plain(L.withVisualizer(media, "playing").center), ["media", "visualizer", "clock"]);
    assert.deepStrictEqual(plain(L.withVisualizer({}, "playing")), { right: ["visualizer"] });
});
test("Cava.barVisible: always, or while something plays", () => {
    assert.strictEqual(CV.barVisible("always", false), true);
    assert.strictEqual(CV.barVisible("playing", true), true);
    assert.strictEqual(CV.barVisible("playing", false), false);
    // A layout that lists the section itself while the setting is off.
    assert.strictEqual(CV.barVisible("off", true), true);
    assert.strictEqual(CV.barVisible("off", false), false);
});

const PK = tryLoad("core/Polkit.js");
test("Polkit.identityLabel: names first, then the user or group from the string", () => {
    assert.strictEqual(PK.identityLabel({ displayName: "Deniz Kaya", string: "unix-user:deniz" }), "Deniz Kaya");
    assert.strictEqual(PK.identityLabel({ displayName: "", string: "unix-user:root" }), "root");
    assert.strictEqual(PK.identityLabel({ string: "unix-group:wheel", isGroup: true }), "group wheel");
    assert.strictEqual(PK.identityLabel(null), "");
});
test("Polkit.actionLabel: well-known actions in words, others empty", () => {
    assert.strictEqual(PK.actionLabel("org.freedesktop.policykit.exec"), "Run a program as administrator");
    assert.strictEqual(PK.actionLabel("org.freedesktop.udisks2.filesystem-mount-system"), "Mount or change disks");
    assert.strictEqual(PK.actionLabel("org.freedesktop.systemd1.manage-units"), "Manage system services");
    assert.strictEqual(PK.actionLabel("org.freedesktop.NetworkManager.settings.modify.system"), "Change network settings");
    assert.strictEqual(PK.actionLabel("org.freedesktop.login1.reboot-multiple-sessions"), "Power off or restart");
    assert.strictEqual(PK.actionLabel("org.example.unknown"), "");
    assert.strictEqual(PK.actionLabel(""), "");
});

test("Widgets.parseInstall: installed ids and errors from widget-install.sh", () => {
    const r = WG.parseInstall("#installed org.example.a /w/org.example.a\n#error org.sxmshell.clock: built-in names are reserved\n\n#installed org.example.b /w/org.example.b\n");
    assert.deepStrictEqual(plain(r.installed), ["org.example.a", "org.example.b"]);
    assert.deepStrictEqual(plain(r.errors), ["org.sxmshell.clock: built-in names are reserved"]);
    assert.deepStrictEqual(plain(WG.parseInstall("")), { installed: [], errors: [] });
});
test("Widgets.sourceUrl: what the install field accepts", () => {
    assert.strictEqual(WG.sourceUrl("  someone/sxm-widgets "), "someone/sxm-widgets");
    assert.strictEqual(WG.sourceUrl("https://github.com/someone/sxm-widgets"), "https://github.com/someone/sxm-widgets");
    assert.strictEqual(WG.sourceUrl("https://codeberg.org/a/b.git"), "https://codeberg.org/a/b.git");
    for (const bad of ["", "ssh://h/x", "ext::sh", "-x", "foo", "http://example.com/x", "a/b/c", "https://"])
        assert.strictEqual(WG.sourceUrl(bad), "", bad);
});

test("Wallpaper.workspaceChanges: each screen gets its workspace's picture, else the shared one", () => {
    const map = { "1": "/p/sea.jpg", "3": "/p/fern.jpg" };
    const screens = [{ name: "DP-1", workspace: 1 }, { name: "HDMI-A-1", workspace: 2 }];
    assert.deepStrictEqual(plain(WP.workspaceChanges(screens, map, "/p/dunes.jpg", {})), [
        { output: "DP-1", path: "/p/sea.jpg" },
        { output: "HDMI-A-1", path: "/p/dunes.jpg" }
    ]);
});
test("Wallpaper.workspaceChanges: only screens whose picture changes; nothing without a picture", () => {
    const map = { "1": "/p/sea.jpg", "3": "/p/fern.jpg" };
    const shown = { "DP-1": "/p/sea.jpg", "HDMI-A-1": "/p/dunes.jpg" };
    assert.deepStrictEqual(plain(WP.workspaceChanges([{ name: "DP-1", workspace: 1 }, { name: "HDMI-A-1", workspace: 3 }], map, "/p/dunes.jpg", shown)),
        [{ output: "HDMI-A-1", path: "/p/fern.jpg" }]);
    assert.deepStrictEqual(plain(WP.workspaceChanges([{ name: "DP-1", workspace: 2 }], {}, "", {})), []);
    // A workspace id given as a number or a string finds the same entry.
    assert.deepStrictEqual(plain(WP.workspaceChanges([{ name: "DP-1", workspace: "3" }], map, "", {})), [{ output: "DP-1", path: "/p/fern.jpg" }]);
});
test("Wallpaper.groupByPath: one wallpaper.sh run per picture", () => {
    assert.deepStrictEqual(plain(WP.groupByPath([{ output: "DP-1", path: "/a" }, { output: "DP-2", path: "/b" }, { output: "DP-3", path: "/a" }])),
        [{ path: "/a", outputs: ["DP-1", "DP-3"] }, { path: "/b", outputs: ["DP-2"] }]);
});

const THEME_CFG = {
    preset: "custom", mode: "dark",
    colors: { primary: "#E9B98C", secondary: "", tertiary: "", accent: "#dc143c", background: "", surface: "" },
    radius: 14, surfaceTint: 0.1, transparency: 0.2, material: "glass", blur: true, blurSize: 8, blurPasses: 3,
    applyCompositorBlur: true, shadow: 0.3, animationSpeed: 1, fontFamily: "Inter", monoFamily: "JetBrains Mono",
    iconFamily: "Material Symbols Rounded", wallpaper: "/home/sxm/Pictures/dunes.jpg", source: "wallpaper"
};
test("Import.exportTheme: the look only, not this machine's paths", () => {
    const f = JSON.parse(I.exportTheme(THEME_CFG, "Dusk"));
    assert.strictEqual(f.sxmshellTheme, 1);
    assert.strictEqual(f.name, "Dusk");
    assert.strictEqual(f.theme.colors.primary, "#e9b98c");
    assert.strictEqual(f.theme.material, "glass");
    for (const k of ["wallpaper", "source", "applyCompositorBlur"])
        assert.strictEqual(f.theme[k], undefined, k);
});
test("Import.parseThemeFile: a round trip gives the same look", () => {
    const r = I.parseThemeFile(I.exportTheme(THEME_CFG, "Dusk"));
    assert.deepStrictEqual(plain(r.errors), []);
    assert.strictEqual(r.name, "Dusk");
    assert.strictEqual(r.theme.radius, 14);
    assert.strictEqual(r.theme.colors.accent, "#dc143c");
    assert.strictEqual(r.theme.colors.secondary, "");
});
test("Import.parseThemeFile: bad values are dropped and named, the rest kept", () => {
    const r = I.parseThemeFile(JSON.stringify({ sxmshellTheme: 1, name: "X", theme: {
        mode: "sepia", radius: 400, transparency: 0.5, colors: { primary: "red", accent: "#123456" },
        material: "glass", fontFamily: "Inter\"; rm", wallpaper: "/etc/passwd", extra: 1 } }));
    assert.strictEqual(r.theme.mode, undefined);
    assert.strictEqual(r.theme.radius, undefined);
    assert.strictEqual(r.theme.transparency, 0.5);
    assert.strictEqual(r.theme.colors.primary, undefined);
    assert.strictEqual(r.theme.colors.accent, "#123456");
    assert.strictEqual(r.theme.fontFamily, undefined);
    assert.strictEqual(r.theme.wallpaper, undefined);
    assert.ok(r.errors.some(e => e.indexOf("mode") >= 0) && r.errors.some(e => e.indexOf("radius") >= 0) && r.errors.some(e => e.indexOf("colors.primary") >= 0), JSON.stringify(r.errors));
});
test("Import.parseThemeFile: not a theme file", () => {
    assert.deepStrictEqual(plain(I.parseThemeFile("{nope").errors), ["not a JSON file"]);
    assert.deepStrictEqual(plain(I.parseThemeFile('{"theme":{}}').errors), ["not an SxMshell theme file"]);
    assert.deepStrictEqual(plain(I.parseThemeFile('{"sxmshellTheme":9,"theme":{}}').errors), ["made by a newer SxMshell (format 9)"]);
});
test("Import.themeFileName: a safe file name from the theme name", () => {
    assert.strictEqual(I.themeFileName("Dusk over Bosphorus"), "dusk-over-bosphorus.json");
    assert.strictEqual(I.themeFileName("../../x"), "x.json");
    assert.strictEqual(I.themeFileName("  "), "theme.json");
});

const HY = tryLoad("core/Hypr.js");

test("Hypr.luaDispatch maps workspace numbers and relative moves", () => {
    assert.strictEqual(HY.luaDispatch("workspace 4"), 'hl.dsp.focus({ workspace = 4 })');
    assert.strictEqual(HY.luaDispatch("workspace e+1"), 'hl.dsp.focus({ workspace = "e+1" })');
    assert.strictEqual(HY.luaDispatch("workspace e-1"), 'hl.dsp.focus({ workspace = "e-1" })');
    // Next / previous including empty ones (a new workspace past the last).
    assert.strictEqual(HY.luaDispatch("workspace r+1"), 'hl.dsp.focus({ workspace = "r+1" })');
    assert.strictEqual(HY.luaDispatch("workspace r-1"), 'hl.dsp.focus({ workspace = "r-1" })');
});

test("Hypr.luaDispatch maps focuswindow and exit", () => {
    assert.strictEqual(HY.luaDispatch("focuswindow address:0x2a"), 'hl.dsp.focus({ window = "address:0x2a" })');
    assert.strictEqual(HY.luaDispatch("exit"), "hl.dsp.exit()");
});

test("Hypr.luaDispatch refuses what it cannot translate safely", () => {
    assert.strictEqual(HY.luaDispatch("exec rm -rf ~"), "");
    assert.strictEqual(HY.luaDispatch('workspace 1"); os.exit("'), "");
    assert.strictEqual(HY.luaDispatch(""), "");
});

test("Hypr.dispatchText keeps the classic text unless the config is Lua", () => {
    assert.strictEqual(HY.dispatchText("workspace 3", false), "workspace 3");
    assert.strictEqual(HY.dispatchText("workspace 3", true), 'hl.dsp.focus({ workspace = 3 })');
    assert.strictEqual(HY.isLuaProbe("lua\n"), true);
    assert.strictEqual(HY.isLuaProbe("conf"), false);
    assert.strictEqual(HY.isLuaProbe(""), false);
});

test("Hypr.hyprColor turns #rrggbb into Hyprland's rgba() with an alpha", () => {
    assert.strictEqual(HY.hyprColor("#DC143C", 0xee), "rgba(dc143cee)");
    assert.strictEqual(HY.hyprColor("#ffdc143c", 0xff), "rgba(dc143cff)");
    assert.strictEqual(HY.hyprColor("red", 0xff), "");
});

test("Hypr.themeLua writes borders, rounding and (only when asked) blur", () => {
    const t = { active: ["#dc143c", "#ff2d55"], inactive: "#3a2a2e", rounding: 12 };
    const lua = HY.themeLua(t);
    assert.ok(lua.includes('active_border = { colors = { "rgba(dc143cee)", "rgba(ff2d55ee)" }, angle = 45 }'), lua);
    assert.ok(lua.includes('inactive_border = "rgba(3a2a2eaa)"'), lua);
    assert.ok(lua.includes("rounding = 12"), lua);
    assert.ok(!lua.includes("blur"), lua);
    const withBlur = HY.themeLua(Object.assign({ blur: { enabled: true, size: 8, passes: 2, vibrancy: 0.2, noise: 0.01 } }, t));
    assert.ok(withBlur.includes("blur = { enabled = true, size = 8, passes = 2, vibrancy = 0.2, noise = 0.01 }"), withBlur);
});

test("Hypr.themeLua skips colours it cannot read instead of writing bad Lua", () => {
    const lua = HY.themeLua({ active: ['"); os.exit("', "#ff2d55"], inactive: "#3a2a2e", rounding: 12.7 });
    assert.ok(!lua.includes("os.exit"), lua);
    assert.ok(lua.includes('colors = { "rgba(ff2d55ee)" }'), lua);
    assert.ok(lua.includes("rounding = 13"), lua);
});

test("Hypr.animationPreset: curves and window/workspace animations per preset", () => {
    const smooth = HY.animationPreset("smooth");
    assert.ok(smooth.curves.length > 0 && smooth.animations.length > 0);
    assert.ok(smooth.animations.some(a => a.leaf === "windows"));
    assert.ok(smooth.animations.some(a => a.leaf === "workspaces"));
    assert.ok(HY.animationPreset("bouncy").curves.some(c => c.points[0][1] > 1 || c.points[1][1] > 1), "bouncy overshoots");
    assert.strictEqual(HY.animationPreset("off"), null);
    assert.deepStrictEqual(plain(HY.animationPreset("nope")), plain(smooth));
});
test("Hypr.themeLua/themeKeywords: animations on with a preset, off for game mode", () => {
    const t = { active: ["#dc143c"], inactive: "#3a2a2e", rounding: 12 };
    const on = HY.themeLua(Object.assign({ animations: { enabled: true, preset: "snappy" } }, t));
    assert.ok(on.indexOf("animations = { enabled = true }") >= 0);
    assert.ok(on.indexOf('hl.curve("sxm_snappy"') >= 0, on);
    assert.ok(on.indexOf("pcall(") >= 0, "preset calls are guarded");
    const off = HY.themeLua(Object.assign({ animations: { enabled: false, preset: "snappy" } }, t));
    assert.ok(off.indexOf("animations = { enabled = false }") >= 0);
    assert.ok(off.indexOf("hl.curve") < 0);
    const k = HY.themeKeywords(Object.assign({ animations: { enabled: true, preset: "smooth" } }, t));
    assert.ok(k.indexOf("keyword animations:enabled 1") >= 0);
    assert.ok(/keyword bezier sxm_smooth,[0-9.]+,[0-9.]+,[0-9.]+,[0-9.]+/.test(k), k);
    assert.ok(/keyword animation windows,1,[0-9.]+,sxm_smooth/.test(k), k);
    assert.ok(HY.themeKeywords(Object.assign({ animations: { enabled: false } }, t)).indexOf("keyword animations:enabled 0") >= 0);
    // Without the field nothing about animations is written.
    assert.ok(HY.themeLua(t).indexOf("animations") < 0);
});
test("Hypr.animationPreset: new presets, workspace style and speed", () => {
    for (const id of ["slide", "fade", "zoom"]) {
        const p = HY.animationPreset(id);
        assert.ok(p && p.curves[0].name === "sxm_" + id, id);
    }
    assert.deepStrictEqual(plain(HY.animationPresets()), ["smooth", "snappy", "bouncy", "slide", "fade", "zoom", "off"]);
    const ws = l => HY.animationPreset("smooth", l).animations.find(a => a.leaf === "workspaces").style;
    assert.strictEqual(ws("vertical"), "slidevert");
    assert.strictEqual(ws("fade"), "fade");
    assert.strictEqual(ws("auto"), "slide");
    const fast = HY.animationPreset("smooth", "auto", 2).animations.find(a => a.leaf === "windows");
    assert.strictEqual(fast.speed, 2.5);
    assert.strictEqual(HY.animationSpeed(4, 100), 1);
    assert.strictEqual(HY.animationSpeed(1, 4), 0.5);
    assert.strictEqual(HY.animationSpeed(5, "x"), 5);
});

test("Hypr.windowLook: opacity and dimming, kept in range, or nothing", () => {
    assert.strictEqual(HY.windowLook(null), null);
    const w = HY.windowLook({ active: 0.9, inactive: 0.05, fullscreen: true, dim: 3 });
    assert.deepStrictEqual(plain(w), { active: 0.9, inactive: 0.1, fullscreen: 1, dim: 1, seeThrough: true });
    assert.strictEqual(HY.windowLook({ active: 0.85, inactive: 1, fullscreen: false }).fullscreen, 0.85);
    assert.strictEqual(HY.windowLook({ active: 1, inactive: 1, dim: 0 }).seeThrough, false);
});

test("Hypr.themeLua/themeKeywords: window opacity, dimming and opaque Windows programs", () => {
    const t = { active: ["#dc143c"], inactive: "#3a2a2e", rounding: 12 };
    assert.ok(!HY.themeLua(t).includes("opacity"));
    const see = Object.assign({ windows: { active: 0.9, inactive: 0.75, fullscreen: true, dim: 0.2 } }, t);
    const lua = HY.themeLua(see);
    assert.ok(lua.includes("active_opacity = 0.9, inactive_opacity = 0.75, fullscreen_opacity = 1, dim_inactive = true, dim_strength = 0.2"), lua);
    assert.ok(lua.includes('match = { class = "^(.*\\\\.[Ee][Xx][Ee])$" }, opacity = "1.0 override 1.0 override"'), lua);
    const k = HY.themeKeywords(see);
    assert.ok(k.includes("keyword decoration:inactive_opacity 0.75"), k);
    assert.ok(k.includes("keyword decoration:dim_inactive 1"), k);
    assert.ok(k.includes("windowrulev2 opacity 1.0 override 1.0 override,class:^(.*\\.[Ee][Xx][Ee])$"), k);
    // Back to opaque: the values are written once more, without the rule.
    const back = HY.themeLua(Object.assign({ windows: { active: 1, inactive: 1, fullscreen: true, dim: 0 } }, t));
    assert.ok(back.includes("active_opacity = 1, inactive_opacity = 1") && back.includes("dim_inactive = false"), back);
    assert.ok(!back.includes("sxmshell-wine-opaque"), back);
});

test("Hypr.themeKeywords gives the same theme as hyprctl keywords", () => {
    const k = HY.themeKeywords({ active: ["#dc143c", "#ff2d55"], inactive: "#3a2a2e", rounding: 12 });
    assert.strictEqual(k, "keyword general:col.active_border rgba(dc143cee) rgba(ff2d55ee) 45deg ; keyword general:col.inactive_border rgba(3a2a2eaa) ; keyword decoration:rounding 12");
});

test("Wallpaper.startupPick: nothing showing at login brings back the last picture, else the default", () => {
    const D = "/shell/assets/wallpapers/sxm-default.jpg";
    assert.strictEqual(WP.startupPick("", "/p/dunes.jpg", false, D), "/p/dunes.jpg");
    assert.strictEqual(WP.startupPick("", "", false, D), D);
    assert.strictEqual(WP.startupPick("/p/lake.jpg", "/p/dunes.jpg", false, D), "");
    assert.strictEqual(WP.startupPick("", "/p/dunes.jpg", true, D), "");
});

const TM = tryLoad("core/Terminal.js");

test("Terminal.kittyTheme writes kitty colours from theme roles", () => {
    const k = TM.kittyTheme({ surface: "#140c0e", onSurface: "#e8e6e3", onSurfaceVariant: "#b8a9ac", primary: "#dc143c", onPrimary: "#ffffff", accent: "#ff2d55", primaryContainer: "#5a1424", onPrimaryContainer: "#ffd9de", outlineVariant: "#3a2a2e", surfaceContainerHigh: "#2a1f21" });
    const line = name => k.split("\n").find(l => l.split(/\s+/)[0] === name) || "";
    assert.strictEqual(line("background"), "background #140c0e");
    assert.strictEqual(line("foreground"), "foreground #e8e6e3");
    assert.strictEqual(line("cursor"), "cursor #dc143c");
    assert.strictEqual(line("selection_background"), "selection_background #5a1424");
    assert.strictEqual(line("url_color"), "url_color #ff2d55");
    assert.strictEqual(line("active_tab_background"), "active_tab_background #dc143c");
    assert.strictEqual(line("color1"), "color1 #dc143c");
    assert.strictEqual(line("color9"), "color9 #ff2d55");
});

test("Terminal.kittyTheme leaves out what is not a colour", () => {
    const k = TM.kittyTheme({ surface: "#140c0e\ninclude /etc/passwd", onSurface: "#e8e6e3" });
    assert.ok(!k.includes("passwd"), k);
    assert.ok(!/^background/m.test(k), k);
    assert.ok(/^foreground #e8e6e3$/m.test(k), k);
});

// eDP-1: 2880x1800 at 1.5 -> 1920x1200 logical. HDMI-A-1: 3840x2160 at 2,
// turned 90° -> 1080x1920 logical, at 1920x0.
test("Displays.snap puts a dragged screen against the nearest edge, without overlap", () => {
    const m = DP.parseMonitors(monitorsJson);
    // Dropped left of the laptop, a bit low: lands touching its left edge, top-aligned.
    assert.deepStrictEqual(plain(DP.snap(m, "HDMI-A-1", -900, 60)), { x: -1080, y: 0 });
    // Dropped overlapping the laptop's right half: pushed out to its right edge.
    assert.deepStrictEqual(plain(DP.snap(m, "HDMI-A-1", 1500, 10)), { x: 1920, y: 0 });
    // Dropped above: sits on top of the laptop.
    const top = DP.snap(m, "HDMI-A-1", 300, -2500);
    assert.strictEqual(top.y, -1920);
    assert.ok(top.x >= -1080 + 1 && top.x <= 1920 - 1, JSON.stringify(top));
});

test("Displays.snap with one screen keeps it where it was", () => {
    const one = DP.parseMonitors(monitorsJson).slice(0, 1);
    assert.deepStrictEqual(plain(DP.snap(one, "eDP-1", 500, 500)), { x: 0, y: 0 });
});

test("Displays.normalize moves everything so the primary screen sits at 0x0", () => {
    const m = DP.parseMonitors(monitorsJson);
    const n = DP.normalize(m, "HDMI-A-1");
    assert.deepStrictEqual(plain(n.map(x => [x.name, x.x, x.y])), [["eDP-1", -1920, 0], ["HDMI-A-1", 0, 0]]);
    const none = DP.normalize(m.map(x => Object.assign({}, x, { x: x.x + 100, y: x.y + 50 })), "");
    assert.deepStrictEqual(plain(none.map(x => [x.x, x.y])), [[0, 0], [1920, 0]]);
});

test("Displays.luaText writes hl.monitor calls and the primary screen's rules", () => {
    const t = DP.luaText(DP.parseMonitors(monitorsJson), "eDP-1");
    assert.ok(t.includes('pcall(hl.monitor, { output = "eDP-1", mode = "2880x1800@120.00", position = "0x0", scale = 1.5, vrr = 1 })'), t);
    assert.ok(t.includes('pcall(hl.monitor, { output = "HDMI-A-1", mode = "3840x2160@60.00", position = "1920x0", scale = 2, transform = 1 })'), t);
    assert.ok(t.includes('pcall(hl.workspace_rule, { workspace = "1", monitor = "eDP-1", default = true })'), t);
    assert.ok(t.includes("xrandr --output eDP-1 --primary"), t);
    const off = DP.luaText([Object.assign({}, DP.parseMonitors(monitorsJson)[1], { disabled: true })], "");
    assert.ok(off.includes('pcall(hl.monitor, { output = "HDMI-A-1", disabled = true })'), off);
    assert.ok(!off.includes("workspace_rule"), off);
});

test("Displays.luaText and configText refuse odd monitor names", () => {
    const bad = Object.assign({}, DP.parseMonitors(monitorsJson)[0], { name: 'x"); os.exit("' });
    assert.ok(!DP.luaText([bad], bad.name).includes("os.exit"));
    assert.ok(!DP.configText([bad], bad.name).includes("os.exit"));
});

test("Displays.configText adds the primary screen's workspace rule", () => {
    const t = DP.configText(DP.parseMonitors(monitorsJson), "HDMI-A-1");
    assert.ok(t.includes("workspace = 1, monitor:HDMI-A-1, default:true"), t);
    assert.ok(t.includes("exec-once = xrandr --output HDMI-A-1 --primary"), t);
});

test("Hypr.moveWindow: one silent move by address, classic or Lua", () => {
    assert.deepStrictEqual(plain(HY.moveWindow("0x2a", 3, false)), ["movetoworkspacesilent 3,address:0x2a"]);
    // Focusing first would move whatever had focus if the focus failed.
    assert.deepStrictEqual(plain(HY.moveWindow("0x2a", 3, true)), ['hl.dsp.window.move({ workspace = 3, follow = false, window = "address:0x2a" })']);
});

test("Hypr.moveWindow refuses odd addresses and workspaces", () => {
    assert.deepStrictEqual(plain(HY.moveWindow("0x2a; exit", 3, false)), []);
    assert.deepStrictEqual(plain(HY.moveWindow("0x2a", 0, true)), []);
    assert.deepStrictEqual(plain(HY.moveWindow("0x2a", "2,address:0x1", false)), []);
});

test("Overview.withCount: adds empty tiles up to count, keeps the rest", () => {
    const d = { workspaces: [{ id: 1, windows: [{ address: "0x1" }] }, { id: 2, windows: [] }], active: 1, aspect: 1.5 };
    const more = OV.withCount(d, 4);
    assert.deepStrictEqual(plain(more.workspaces.map(w => w.id)), [1, 2, 3, 4]);
    assert.strictEqual(more.workspaces[0].windows.length, 1);
    assert.strictEqual(more.active, 1);
    assert.strictEqual(OV.withCount(d, 1).workspaces.length, 2);
});

test("Overview.firstEmpty: the lowest unused workspace up to the limit", () => {
    assert.strictEqual(OV.firstEmpty([1, 2, 4], 10), 3);
    assert.strictEqual(OV.firstEmpty([], 10), 1);
    assert.strictEqual(OV.firstEmpty([1, 2, 3], 3), -1);
    assert.strictEqual(OV.firstEmpty([1, -98, 2], 10), 3);
    // No limit (0): always the next free number, past any count.
    assert.strictEqual(OV.firstEmpty([1, 2, 3], 0), 4);
    assert.strictEqual(OV.firstEmpty(Array.from({ length: 25 }, (_, i) => i + 1), 0), 26);
});

test("Overview.moveLocal moves a window between workspaces in the model", () => {
    const d = { active: 1, aspect: 1.7, workspaces: [{ id: 1, windows: [{ address: "0xa" }, { address: "0xb" }] }, { id: 2, windows: [] }] };
    const n = OV.moveLocal(d, "0xa", 2);
    assert.deepStrictEqual(plain(n.workspaces.map(w => w.windows.map(x => x.address))), [["0xb"], ["0xa"]]);
    assert.strictEqual(d.workspaces[0].windows.length, 2, "the old model is not changed");
    assert.strictEqual(OV.moveLocal(d, "0xa", 1), d, "same workspace: unchanged");
    const grown = OV.moveLocal(d, "0xb", 4);
    assert.deepStrictEqual(plain(grown.workspaces.map(w => w.id)), [1, 2, 3, 4]);
});

const GTK = tryLoad("core/Gtk.js");
const DK = tryLoad("core/Disks.js");
const gtkColors = { surface: "#141414", onSurface: "#e8e6e3", surfaceContainer: "#1e1e1e", surfaceContainerHigh: "#262626", accent: "#e5484d", onPrimary: "#ffffff", outlineVariant: "#3a3a3a" };

test("Gtk.css4 sets libadwaita's named colours from the theme", () => {
    assert.ok(!GTK.__error, "Gtk.js did not load: " + GTK.__error);
    const c = GTK.css4(gtkColors);
    assert.ok(c.includes("@define-color accent_bg_color #e5484d;"));
    assert.ok(c.includes("@define-color accent_color #e5484d;"));
    assert.ok(c.includes("@define-color window_bg_color #141414;"));
    assert.ok(c.includes("@define-color window_fg_color #e8e6e3;"));
    assert.ok(c.includes("@define-color headerbar_bg_color #1e1e1e;"));
});

test("Gtk.css3 colours selections and Adwaita's theme colours", () => {
    const c = GTK.css3(gtkColors);
    assert.ok(c.includes("@define-color theme_selected_bg_color #e5484d;"));
    assert.ok(c.includes("@define-color theme_bg_color #141414;"));
    assert.ok(/selection[^}]*background-color: #e5484d/.test(c));
});

test("Gtk.css refuses values that are not colours", () => {
    const c = GTK.css4(Object.assign({}, gtkColors, { accent: "red; } * { color: x" }));
    assert.ok(!c.includes("red;"));
    assert.ok(!c.includes("accent_bg_color"));
});

test("Gtk.settingsIni sets the dark preference and keeps the rest", () => {
    assert.strictEqual(GTK.settingsIni("", true), "[Settings]\ngtk-application-prefer-dark-theme=1\n");
    assert.strictEqual(GTK.settingsIni("[Settings]\ngtk-font-name=Inter 11\n", false), "[Settings]\ngtk-application-prefer-dark-theme=0\ngtk-font-name=Inter 11\n");
    assert.strictEqual(GTK.settingsIni("[Settings]\ngtk-application-prefer-dark-theme=0\ngtk-icon-theme-name=Papirus\n", true), "[Settings]\ngtk-application-prefer-dark-theme=1\ngtk-icon-theme-name=Papirus\n");
    assert.strictEqual(GTK.settingsIni("gtk-font-name=Inter\n", true), "[Settings]\ngtk-application-prefer-dark-theme=1\ngtk-font-name=Inter\n");
});

const lsblk = JSON.stringify({ blockdevices: [
    { name: "nvme0n1", path: "/dev/nvme0n1", type: "disk", size: 512110190592, model: "Samsung SSD 980", rm: false, children: [
        { name: "nvme0n1p1", path: "/dev/nvme0n1p1", type: "part", size: 1073741824, fstype: "vfat", label: null, uuid: "AAAA-1111", mountpoints: ["/boot"] },
        { name: "nvme0n1p2", path: "/dev/nvme0n1p2", type: "part", size: 510000000000, fstype: "ext4", label: null, uuid: "u-root", mountpoints: ["/"] }
    ] },
    { name: "sda", path: "/dev/sda", type: "disk", size: 1000204886016, model: "ST1000DM010", rm: false, children: [
        { name: "sda1", path: "/dev/sda1", type: "part", size: 1000203837440, fstype: "ntfs", label: "Oyunlar", uuid: "u-games", mountpoints: [null] }
    ] },
    { name: "sdb", path: "/dev/sdb", type: "disk", size: 500107862016, model: "WDC WD5000", rm: false, fstype: "ext4", label: "Yedek", uuid: "u-backup", mountpoints: ["/run/media/deniz/Yedek"] },
    { name: "sdc", path: "/dev/sdc", type: "disk", size: 240000000000, model: "SSD", rm: false, children: [
        { name: "sdc1", path: "/dev/sdc1", type: "part", size: 16000000, fstype: null, uuid: null, mountpoints: [null] },
        { name: "sdc2", path: "/dev/sdc2", type: "part", size: 8000000000, fstype: "swap", uuid: "u-swap", mountpoints: ["[SWAP]"] }
    ] },
    { name: "zram0", path: "/dev/zram0", type: "disk", size: 4000000000, fstype: "swap", mountpoints: ["[SWAP]"] }
] });

test("Disks.parse lists filesystems: system ones flagged, swap and empty skipped", () => {
    assert.ok(!DK.__error, "Disks.js did not load: " + DK.__error);
    const l = plain(DK.parse(lsblk));
    assert.deepStrictEqual(l.map(d => d.path), ["/dev/nvme0n1p1", "/dev/nvme0n1p2", "/dev/sda1", "/dev/sdb"]);
    const games = l.find(d => d.path === "/dev/sda1");
    assert.strictEqual(games.name, "Oyunlar");
    assert.strictEqual(games.mounted, "");
    assert.strictEqual(games.system, false);
    assert.strictEqual(games.disk, "ST1000DM010");
    assert.strictEqual(games.uuid, "u-games");
    assert.strictEqual(l.find(d => d.path === "/dev/nvme0n1p2").system, true);
    assert.strictEqual(l.find(d => d.path === "/dev/nvme0n1p1").system, true);
    assert.strictEqual(l.find(d => d.path === "/dev/sdb").mounted, "/run/media/deniz/Yedek");
    assert.deepStrictEqual(plain(DK.parse("not json")), []);
});

test("Disks.parse: a btrfs root listed by a subvolume is still the system disk", () => {
    const j = JSON.stringify({ blockdevices: [{ name: "nvme0n1", type: "disk", model: "Samsung", children: [
        { name: "nvme0n1p2", path: "/dev/nvme0n1p2", type: "part", fstype: "btrfs", size: 5e11, mountpoints: ["/var/log", "/home", "/", "/var/cache/pacman/pkg"] },
        { name: "nvme0n1p3", path: "/dev/nvme0n1p3", type: "part", fstype: "ext4", size: 1e11, mountpoints: ["/var/lib/docker"] },
        { name: "nvme0n1p4", path: "/dev/nvme0n1p4", type: "part", fstype: "ext4", size: 1e11, mountpoints: ["/mnt/data"] }] }] });
    const l = plain(DK.parse(j));
    const root = l.find(d => d.path === "/dev/nvme0n1p2");
    assert.strictEqual(root.system, true);
    assert.strictEqual(root.mounted, "/");
    assert.strictEqual(l.find(d => d.path === "/dev/nvme0n1p3").system, true);
    assert.strictEqual(l.find(d => d.path === "/dev/nvme0n1p4").system, false);
});

test("Disks.size reads like a file manager", () => {
    assert.strictEqual(DK.size(1000204886016), "1.0 TB");
    assert.strictEqual(DK.size(500107862016), "500 GB");
    assert.strictEqual(DK.size(16000000), "16 MB");
});

test("Disks.toMount: login mounts not mounted yet", () => {
    const l = DK.parse(lsblk);
    assert.deepStrictEqual(plain(DK.toMount(l, ["u-games", "u-backup", "u-missing"])), ["/dev/sda1"]);
});

const KB = tryLoad("core/Keybinds.js");

test("Keybinds: defaults, with Win+M moving the window to the other monitor", () => {
    assert.ok(!KB.__error, "Keybinds.js did not load: " + KB.__error);
    const by = {};
    for (const b of KB.effective({}, []))
        by[b.id] = b.keys;
    assert.strictEqual(by.lock, "SUPER + L");
    assert.strictEqual(by["monitor-next"], "SUPER + M");
    assert.strictEqual(by.launcher, "SUPER + SPACE");
});

test("Keybinds.effective: a changed key, a turned-off one and an added one", () => {
    const l = plain(KB.effective({ launcher: "SUPER + D", power: "" }, [{ keys: "SUPER + B", action: "exec", arg: "zen-browser" }]));
    assert.strictEqual(l.find(b => b.id === "launcher").keys, "SUPER + D");
    assert.strictEqual(l.find(b => b.id === "power").keys, "");
    const extra = l.find(b => b.custom);
    assert.deepStrictEqual([extra.keys, extra.action, extra.arg], ["SUPER + B", "exec", "zen-browser"]);
});

test("Keybinds.normalize: one spelling for a key combination", () => {
    assert.strictEqual(KB.normalize("super+shift+s"), "SUPER + SHIFT + S");
    assert.strictEqual(KB.normalize(" ctrl +  Super + q "), "SUPER + CTRL + Q");
    assert.strictEqual(KB.normalize("Print"), "Print");
    assert.strictEqual(KB.normalize("SUPER + "), "");
    assert.strictEqual(KB.normalize("SUPER + Q; exit"), "");
});

test("Keybinds.fromEvent: a key press in the recorder", () => {
    // Qt: Meta = Super, 0x04000000 Ctrl, 0x02000000 Shift, 0x08000000 Alt.
    assert.strictEqual(KB.fromEvent(0x4d, 0x10000000), "SUPER + M");
    assert.strictEqual(KB.fromEvent(0x53, 0x10000000 | 0x02000000), "SUPER + SHIFT + S");
    assert.strictEqual(KB.fromEvent(0x01000004, 0x10000000), "SUPER + RETURN");
    assert.strictEqual(KB.fromEvent(0x01000009, 0), "Print");
    // A modifier alone is not a combination yet.
    assert.strictEqual(KB.fromEvent(0x01000022, 0x10000000), "");
});

test("Keybinds.conflicts: two actions on the same keys", () => {
    const l = KB.effective({ launcher: "SUPER + A" }, []);
    assert.deepStrictEqual(plain(KB.conflicts(l)), ["SUPER + A"]);
    assert.deepStrictEqual(plain(KB.conflicts(KB.effective({}, []))), []);
});

test("Keybinds.luaData: plain data for sxmshell.lua, strings escaped", () => {
    const t = KB.luaData({ launcher: "SUPER + D", power: "" }, [{ keys: "SUPER + B", action: "exec", arg: 'say "hi"\nrm' }], true);
    assert.ok(t.startsWith("-- Written by SxMshell"), t);
    assert.ok(t.includes('["launcher"] = "SUPER + D"'), t);
    assert.ok(t.includes('["power"] = ""'), t);
    assert.ok(t.includes('arg = "say \\"hi\\"\\010rm"'), t);
    assert.ok(t.includes("altgr_right_ctrl = true"), t);
    // Only known actions and clean keys get through.
    const bad = KB.luaData({ nope: "SUPER + X", lock: "SUPER + L; os.exit()" }, [{ keys: "SUPER + C", action: "os.exit" }], false);
    assert.ok(!bad.includes("nope") && !bad.includes("os.exit"), bad);
});

test("Keybinds.confBatch: the same for a classic config", () => {
    const b = KB.confBatch({ launcher: "SUPER + D" }, [{ keys: "SUPER + B", action: "exec", arg: "zen-browser" }], true);
    assert.ok(b.includes("keyword unbind SUPER,SPACE"), b);
    assert.ok(b.includes("keyword bind SUPER,D,global,sxmshell:launcher"), b);
    assert.ok(b.includes("keyword bind SUPER,B,exec,zen-browser"), b);
    assert.ok(b.includes("keyword bind SUPER,M,movewindow,mon:+1"), b);
});

const LG = tryLoad("core/Logind.js");

test("Logind.sessionPath: the object path from gdbus call", () => {
    assert.ok(!LG.__error, "Logind.js did not load: " + LG.__error);
    assert.strictEqual(LG.sessionPath("(objectpath '/org/freedesktop/login1/session/_32',)\n"), "/org/freedesktop/login1/session/_32");
    assert.strictEqual(LG.sessionPath("Error: GDBus.Error:org.freedesktop.login1.NoSuchSession"), "");
});

test("Logind.isLock: our session's Lock signal only", () => {
    const p = "/org/freedesktop/login1/session/_32";
    assert.strictEqual(LG.isLock("/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Lock ()", p), true);
    assert.strictEqual(LG.isLock("/org/freedesktop/login1/session/_35: org.freedesktop.login1.Session.Lock ()", p), false);
    assert.strictEqual(LG.isLock("/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Unlock ()", p), false);
    assert.strictEqual(LG.isLock("/org/freedesktop/login1/session/_32: org.freedesktop.DBus.Properties.PropertiesChanged ('org.freedesktop.login1.Session', {'LockedHint': <true>}, @as [])", p), false);
});

// --- per-monitor brightness ---------------------------------------------------
const BR = tryLoad("core/BrightnessParse.js");
const BR_OUT = [
    "#detect",
    "Display 1",
    "   I2C bus:          /dev/i2c-4",
    "   DRM connector:    card1-DP-1",
    "   Monitor:          DEL:DELL U2720Q:AB12",
    "",
    "Display 2",
    "   I2C bus:          /dev/i2c-7",
    "   DRM connector:    card1-HDMI-A-1",
    "   Monitor:          GSM:LG ULTRAGEAR:",
    "",
    "Invalid display",
    "   I2C bus:          /dev/i2c-9",
    "   DRM connector:    card1-DP-2",
    "",
    "#vcp 4",
    "VCP 10 C 35 100",
    "#vcp 7",
    "Display not found",
    "#backlight",
    "intel_backlight,backlight,600,50%,1200",
    ""
].join("\n");

test("Brightness.parse: ddc monitors by connector, with their value", () => {
    assert.ok(!BR.__error, "BrightnessParse.js did not load: " + BR.__error);
    const r = BR.parse(BR_OUT);
    const dp = r.find(m => m.output === "DP-1");
    assert.deepStrictEqual(JSON.parse(JSON.stringify(dp)), { kind: "ddc", output: "DP-1", id: "4", value: 0.35 });
    // Found but its value could not be read: listed, value unknown.
    const hdmi = r.find(m => m.output === "HDMI-A-1");
    assert.strictEqual(hdmi.kind, "ddc");
    assert.strictEqual(hdmi.value, -1);
    // "Invalid display" (no DDC) is not offered.
    assert.ok(!r.find(m => m.output === "DP-2"));
});

test("Brightness.parse: a backlight is the internal panel", () => {
    const b = BR.parse(BR_OUT).find(m => m.kind === "backlight");
    assert.strictEqual(b.id, "intel_backlight");
    assert.strictEqual(b.output, "");
    assert.strictEqual(b.value, 0.5);
    assert.strictEqual(BR.parse("").length, 0);
    assert.strictEqual(BR.parse("#detect\nNo displays found.\n#backlight\n").length, 0);
});

test("Brightness.internal: eDP, LVDS and DSI outputs", () => {
    assert.ok(BR.internal("eDP-1"));
    assert.ok(BR.internal("LVDS-1"));
    assert.ok(BR.internal("DSI-1"));
    assert.ok(!BR.internal("DP-1"));
    assert.ok(!BR.internal("HDMI-A-1"));
});

test("Brightness.command: ddcutil by bus, brightnessctl by device, clamped", () => {
    assert.deepStrictEqual(JSON.parse(JSON.stringify(BR.command({ kind: "ddc", id: "4" }, 0.42))), ["ddcutil", "--bus", "4", "--noverify", "setvcp", "10", "42"]);
    assert.deepStrictEqual(JSON.parse(JSON.stringify(BR.command({ kind: "backlight", id: "intel_backlight" }, 0))), ["brightnessctl", "-q", "-d", "intel_backlight", "set", "1%"]);
    assert.deepStrictEqual(JSON.parse(JSON.stringify(BR.command({ kind: "ddc", id: "4" }, 7))), ["ddcutil", "--bus", "4", "--noverify", "setvcp", "10", "100"]);
});

// --- cursor ----------------------------------------------------------------
const CU = tryLoad("core/Cursor.js");
test("Cursor.parseThemes: cursor themes from the icon folders, once each", () => {
    assert.ok(!CU.__error, "Cursor.js did not load: " + CU.__error);
    const out = "/usr/share/icons/Adwaita/cursors\n/usr/share/icons/Bibata-Modern-Ice/cursors\n/home/u/.local/share/icons/Bibata-Modern-Classic/cursors\n/home/u/.icons/Adwaita/cursors\n/usr/share/icons/default/cursors\n\n";
    assert.strictEqual(JSON.stringify(CU.parseThemes(out)), JSON.stringify(["Adwaita", "Bibata-Modern-Classic", "Bibata-Modern-Ice"]));
});
test("Cursor.pick: auto is Bibata in the mode's shade, with fallbacks", () => {
    const all = ["Adwaita", "Bibata-Modern-Classic", "Bibata-Modern-Ice"];
    assert.strictEqual(CU.pick("auto", true, all), "Bibata-Modern-Classic");
    assert.strictEqual(CU.pick("auto", false, all), "Bibata-Modern-Ice");
    assert.strictEqual(CU.pick("Adwaita", true, all), "Adwaita");
    // Not installed (any more): like auto.
    assert.strictEqual(CU.pick("Gone", true, all), "Bibata-Modern-Classic");
    assert.strictEqual(CU.pick("auto", false, ["Bibata-Modern-Classic", "Adwaita"]), "Bibata-Modern-Classic");
    assert.strictEqual(CU.pick("auto", true, ["Adwaita"]), "Adwaita");
    // Nothing scanned yet: nothing to set.
    assert.strictEqual(CU.pick("auto", true, []), "");
});
test("Cursor.size: one of the offered sizes", () => {
    assert.strictEqual(CU.size(32), 32);
    assert.strictEqual(CU.size(0), 24);
    assert.strictEqual(CU.size(500), 48);
});

test("Widgets.duplicate: a copy with the next id, nudged and kept on screen", () => {
    const list = [{ id: "w1", widget: "clock", screen: "DP-1", x: 100, y: 100, width: 240, height: 160, style: "glass", opacity: 0.6, settings: { seconds: true } },
        { id: "w4", widget: "notes", screen: "DP-1", x: 0, y: 0, width: 200, height: 200, settings: {} }];
    const d = WG.duplicate(list[0], list, 1920, 1080);
    assert.strictEqual(d.id, "w5");
    assert.strictEqual(d.widget, "clock");
    assert.strictEqual(d.x, 128);
    assert.strictEqual(d.y, 128);
    assert.strictEqual(d.style, "glass");
    assert.deepStrictEqual(plain(d.settings), { seconds: true });
    // Its own settings object, not the original's.
    d.settings.seconds = false;
    assert.strictEqual(list[0].settings.seconds, true);
    // At the bottom-right corner it goes up-left instead.
    const e = WG.duplicate({ id: "w1", widget: "clock", screen: "DP-1", x: 1680, y: 920, width: 240, height: 160, settings: {} }, list, 1920, 1080);
    assert.strictEqual(e.x, 1648);
    assert.strictEqual(e.y, 888);
});
test("Widgets.restack: front puts it last (drawn on top), back first", () => {
    const list = [{ id: "w1" }, { id: "w2" }, { id: "w3" }];
    assert.deepStrictEqual(plain(WG.restack(list, "w1", true).map(i => i.id)), ["w2", "w3", "w1"]);
    assert.deepStrictEqual(plain(WG.restack(list, "w3", false).map(i => i.id)), ["w3", "w1", "w2"]);
    assert.deepStrictEqual(plain(WG.restack(list, "nope", true).map(i => i.id)), ["w1", "w2", "w3"]);
});

// ---- Tools (core/Tools.js) ---------------------------------------------------
const TL = tryLoad("core/Tools.js");
test("Tools.js loads", () => assert.ok(!TL.__error, TL.__error));
test("Tools.recordFile: dated mp4 name", () => {
    assert.strictEqual(TL.recordFile(new Date(2026, 11, 10, 9, 5, 7)), "Recording_2026-12-10_09-05-07.mp4");
});
test("Tools.parseColor: hyprpicker's hex, uppercase, else empty", () => {
    assert.strictEqual(TL.parseColor("#a1b2c3\n"), "#A1B2C3");
    assert.strictEqual(TL.parseColor("a1b2c3"), "#A1B2C3");
    assert.strictEqual(TL.parseColor(""), "");
    assert.strictEqual(TL.parseColor("Error: cancelled"), "");
});
test("Tools.pushColor: newest first, no repeats, at most 8", () => {
    assert.deepStrictEqual(plain(TL.pushColor(["#111111", "#222222"], "#222222")), ["#222222", "#111111"]);
    const many = ["#000001", "#000002", "#000003", "#000004", "#000005", "#000006", "#000007", "#000008"];
    const r = TL.pushColor(many, "#FFFFFF");
    assert.strictEqual(r.length, 8);
    assert.strictEqual(r[0], "#FFFFFF");
    assert.strictEqual(r[7], "#000007");
    assert.deepStrictEqual(plain(TL.pushColor(["#111111"], "")), ["#111111"]);
});
test("Tools.ocrPreview: one line, shortened, with the length", () => {
    assert.deepStrictEqual(plain(TL.ocrPreview("Merhaba\n  dünya ")), { chars: 13, preview: "Merhaba dünya" });
    const long = TL.ocrPreview("a".repeat(100));
    assert.strictEqual(long.preview.length, 61);
    assert.ok(long.preview.endsWith("…"));
});
test("Tools.elapsed: m:ss and h:mm:ss", () => {
    assert.strictEqual(TL.elapsed(0), "0:00");
    assert.strictEqual(TL.elapsed(75), "1:15");
    assert.strictEqual(TL.elapsed(3725), "1:02:05");
});

// ---- Keyboard layout, low battery (core/Keyboard.js, core/Battery.js) -------
const KBL = tryLoad("core/Keyboard.js");
test("Keyboard.parse: the main keyboard's layouts and the active one", () => {
    const json = JSON.stringify({ mice: [], keyboards: [
        { name: "power-button", layout: "us", active_keymap: "English (US)", main: false },
        { name: "at-translated-set-2-keyboard", layout: "tr,us", variant: ",", active_keymap: "English (US)", main: true }
    ] });
    const k = KBL.parse(json);
    assert.deepStrictEqual(plain(k.layouts), ["tr", "us"]);
    assert.strictEqual(k.active, "English (US)");
    assert.strictEqual(k.keyboard, "at-translated-set-2-keyboard");
    assert.strictEqual(KBL.parse("not json").layouts.length, 0);
    // No main flag: the first keyboard with a layout.
    assert.strictEqual(KBL.parse(JSON.stringify({ keyboards: [{ name: "k", layout: "de", active_keymap: "German" }] })).active, "German");
});
test("Keyboard.short: a short code for the bar", () => {
    assert.strictEqual(KBL.short("Turkish", ["tr", "us"]), "TR");
    assert.strictEqual(KBL.short("Turkish (F)", ["tr", "us"]), "TR");
    assert.strictEqual(KBL.short("English (US)", ["tr", "us"]), "US");
    assert.strictEqual(KBL.short("German", ["de"]), "DE");
    assert.strictEqual(KBL.short("Klingon", ["tlh"]), "KL");
    assert.strictEqual(KBL.short("", []), "");
});
test("Keyboard.fromEvent: activelayout>>keyboard,Layout name", () => {
    assert.deepStrictEqual(plain(KBL.fromEvent("at-translated-set-2-keyboard,Turkish")), { keyboard: "at-translated-set-2-keyboard", active: "Turkish" });
    assert.deepStrictEqual(plain(KBL.fromEvent("kb,English (US, intl., with dead keys)")), { keyboard: "kb", active: "English (US, intl., with dead keys)" });
});
const BT = tryLoad("core/Battery.js");
test("Battery.level: ok, warn, critical (charging is always ok)", () => {
    assert.strictEqual(BT.level(50, false, 15, 5), "ok");
    assert.strictEqual(BT.level(15, false, 15, 5), "warn");
    assert.strictEqual(BT.level(5, false, 15, 5), "critical");
    assert.strictEqual(BT.level(3, true, 15, 5), "ok");
});
test("Battery.step: tells once per level, acts once at critical", () => {
    let st = "ok";
    let r = BT.step(st, 14, false, 15, 5);
    assert.strictEqual(r.notify, "warn");
    assert.strictEqual(r.act, false);
    st = r.state;
    r = BT.step(st, 13, false, 15, 5);
    assert.strictEqual(r.notify, "");
    r = BT.step(r.state, 5, false, 15, 5);
    assert.strictEqual(r.notify, "critical");
    assert.strictEqual(r.act, true);
    r = BT.step(r.state, 4, false, 15, 5);
    assert.strictEqual(r.act, false);
    // Plugged in: back to ok, so the next drain warns again.
    r = BT.step(r.state, 4, true, 15, 5);
    assert.strictEqual(r.state, "ok");
    assert.strictEqual(BT.step(r.state, 14, false, 15, 5).notify, "warn");
});

// ---- VPN (core/Vpn.js) -------------------------------------------------------
const VP = tryLoad("core/Vpn.js");
test("Vpn.js loads", () => assert.ok(!VP.__error, VP.__error));
test("Vpn.probe: checks each known VPN program only when installed, and NetworkManager", () => {
    const p = VP.probe();
    for (const b of ["mullvad", "nordvpn", "tailscale", "warp-cli", "expressvpn", "windscribe-cli", "piactl", "ivpn", "protonvpn-cli"])
        assert.ok(p.indexOf("command -v " + b + " ") >= 0, b);
    assert.ok(p.indexOf("nmcli -t -f NAME,TYPE,ACTIVE connection show") >= 0);
    // A hung CLI cannot hold the probe.
    assert.ok(p.indexOf("timeout 4 ") >= 0);
});
test("Vpn.parse: installed programs with their state, NetworkManager VPNs", () => {
    const out = [
        "#p mullvad", "Connected to se-got-wg-001 in Gothenburg, Sweden", "Your connection appears to be from: Sweden", "#c 0",
        "#p nordvpn", "Status: Disconnected", "#c 0",
        "#p tailscale", "Tailscale is stopped.", "#c 1",
        "#p warp", "Status update: Connected", "Success", "#c 0",
        "#nm",
        "Work VPN:vpn:no",
        "wg0:wireguard:yes",
        "Office\\: Berlin:vpn:no",
        "Home Wi-Fi:802-11-wireless:yes",
        ""
    ].join("\n");
    const r = VP.parse(out);
    assert.deepStrictEqual(plain(r.providers.map(p => [p.id, p.connected])), [["mullvad", true], ["nordvpn", false], ["tailscale", false], ["warp", true]]);
    assert.strictEqual(r.providers[0].name, "Mullvad VPN");
    assert.strictEqual(r.providers[0].detail, "Connected to se-got-wg-001 in Gothenburg, Sweden");
    assert.deepStrictEqual(plain(r.connections), [{ name: "Work VPN", type: "vpn", active: false }, { name: "wg0", type: "wireguard", active: true }, { name: "Office: Berlin", type: "vpn", active: false }]);
});
test("Vpn status parsers for the other programs", () => {
    const st = (id, text, code) => VP.parse("#p " + id + "\n" + text + "\n#c " + (code ?? 0) + "\n").providers[0].connected;
    assert.strictEqual(st("expressvpn", "Connected to Germany - Frankfurt - 1"), true);
    assert.strictEqual(st("expressvpn", "Not connected"), false);
    assert.strictEqual(st("windscribe", "Connect state: Connected"), true);
    assert.strictEqual(st("windscribe", "Connect state: Disconnected"), false);
    assert.strictEqual(st("pia", "Connected"), true);
    assert.strictEqual(st("pia", "Disconnected"), false);
    assert.strictEqual(st("ivpn", "VPN : CONNECTED"), true);
    assert.strictEqual(st("ivpn", "VPN : DISCONNECTED"), false);
    assert.strictEqual(st("protonvpn", "Status: Connected\nServer: CH#12"), true);
    assert.strictEqual(st("protonvpn", "No active Proton VPN connection."), false);
    assert.strictEqual(st("tailscale", "100.101.102.103  laptop  sxm@  linux  -"), true);
    assert.strictEqual(st("tailscale", "Logged out."), false);
    assert.strictEqual(st("nordvpn", "Status: Connected\nServer: Germany #812"), true);
    assert.strictEqual(st("mullvad", "Disconnected"), false);
    // Exit code 127 or a daemon error: shown, not connected.
    assert.strictEqual(st("mullvad", "Error: Management daemon is not running", 1), false);
});
test("Vpn.command: connect and disconnect for each program and NetworkManager", () => {
    assert.deepStrictEqual(plain(VP.command("mullvad", true)), ["mullvad", "connect"]);
    assert.deepStrictEqual(plain(VP.command("mullvad", false)), ["mullvad", "disconnect"]);
    assert.deepStrictEqual(plain(VP.command("tailscale", true)), ["pkexec", "tailscale", "up"]);
    assert.deepStrictEqual(plain(VP.command("warp", false)), ["warp-cli", "disconnect"]);
    assert.deepStrictEqual(plain(VP.command("protonvpn", true)), ["protonvpn-cli", "connect", "--fastest"]);
    assert.deepStrictEqual(plain(VP.command("nm", true, "Work VPN")), ["nmcli", "connection", "up", "id", "Work VPN"]);
    assert.deepStrictEqual(plain(VP.command("nm", false, "wg0")), ["nmcli", "connection", "down", "id", "wg0"]);
    assert.strictEqual(VP.command("nope", true), null);
});
test("Vpn.matchApps: desktop apps of VPN programs, also GUI-only ones", () => {
    const apps = [
        { id: "mullvad-vpn", name: "Mullvad VPN" },
        { id: "proton.vpn.app.gtk", name: "Proton VPN" },
        { id: "surfshark", name: "Surfshark" },
        { id: "firefox", name: "Firefox" },
        { id: "org.kde.vpnapplet", name: "Something VPN Thing" }
    ];
    const m = VP.matchApps(apps);
    assert.strictEqual(m.mullvad.id, "mullvad-vpn");
    assert.strictEqual(m.protonvpn.id, "proton.vpn.app.gtk");
    assert.strictEqual(m.surfshark.id, "surfshark");
    assert.strictEqual(m.firefox, undefined);
    // Anything else with VPN in its name is listed as "other".
    assert.deepStrictEqual(plain(VP.otherApps(apps, m).map(a => a.id)), ["org.kde.vpnapplet"]);
});

test("Arch.upgradeCommand: a snapshot first when asked and a tool is there", () => {
    assert.strictEqual(A.upgradeCommand("", false), "sudo pacman -Syu");
    assert.strictEqual(A.upgradeCommand("yay", false), "yay -Syu");
    const c = A.upgradeCommand("paru", true);
    assert.ok(c.endsWith("paru -Syu"), c);
    assert.ok(c.indexOf("snapper -c root create") >= 0);
    assert.ok(c.indexOf("timeshift --create") >= 0);
    // snap-pac already snapshots every pacman run: no second one.
    assert.ok(c.indexOf("pacman -Q snap-pac") >= 0);
    // A failed snapshot asks before going on.
    assert.ok(c.indexOf("Continue without a snapshot?") >= 0);
});

// ---- Settings search (core/SettingsSearch.js) --------------------------------
const SSR = tryLoad("core/SettingsSearch.js");
test("SettingsSearch.parseIndex: grep lines to page ids, labels and section titles", () => {
    const out = [
        'SystemPage.qml:        title: I18n.t("Sounds")',
        'SystemPage.qml:            label: I18n.t("Volume change sound")',
        'AppearancePage.qml:            label: I18n.t("Mouse cursor")',
        'KeysPage.qml:  label: I18n.t("Right Ctrl as AltGr")',
        'NotAPage.qml: label: I18n.t("x")',
        ''
    ].join("\n");
    const idx = SSR.parseIndex(out);
    assert.deepStrictEqual(plain(idx), [
        { page: "system", text: "Sounds", section: true },
        { page: "system", text: "Volume change sound", section: false },
        { page: "appearance", text: "Mouse cursor", section: false },
        { page: "keys", text: "Right Ctrl as AltGr", section: false }
    ]);
});
test("SettingsSearch.search: words in any order, Turkish letters, translated or English", () => {
    const idx = [
        { page: "system", text: "Volume change sound", section: false },
        { page: "system", text: "Sounds", section: true },
        { page: "appearance", text: "Mouse cursor", section: false },
        { page: "appearance", text: "Cursor size", section: false }
    ];
    const tr = { "Mouse cursor": "Fare imleci", "Cursor size": "İmleç boyutu", "Volume change sound": "Ses değişince tık sesi", "Sounds": "Sesler" };
    const t = s => tr[s] || s;
    assert.deepStrictEqual(plain(SSR.search(idx, "imleç", t).map(r => r.text).sort()), ["Cursor size", "Mouse cursor"]);
    // Dotless/dotted i and case do not matter.
    assert.deepStrictEqual(plain(SSR.search(idx, "IMLEC", t).map(r => r.text).sort()), ["Cursor size", "Mouse cursor"]);
    // A label starting with the query comes first.
    assert.strictEqual(SSR.search(idx, "ses", t)[0].text, "Sounds");
    assert.strictEqual(SSR.search(idx, "cursor", t).length, 2);
    assert.strictEqual(SSR.search(idx, "boyutu imleç", t)[0].text, "Cursor size");
    assert.strictEqual(SSR.search(idx, " ", t).length, 0);
    assert.strictEqual(SSR.search(idx, "zzz", t).length, 0);
});

// ---- Automatic dark/light (core/AutoMode.js) ---------------------------------
const AM = tryLoad("core/AutoMode.js");
test("AutoMode.bySun: dark before sunrise and after sunset, with a fallback", () => {
    const at = (h, m) => new Date(2026, 11, 10, h, m);
    assert.strictEqual(AM.bySun(at(6, 0), "2026-12-10T07:12", "2026-12-10T16:40"), "dark");
    assert.strictEqual(AM.bySun(at(12, 0), "2026-12-10T07:12", "2026-12-10T16:40"), "light");
    assert.strictEqual(AM.bySun(at(16, 41), "2026-12-10T07:12", "2026-12-10T16:40"), "dark");
    // No weather: 07:00 to 19:00 is light.
    assert.strictEqual(AM.bySun(at(18, 59), "", ""), "light");
    assert.strictEqual(AM.bySun(at(19, 0), "", ""), "dark");
    assert.strictEqual(AM.bySun(at(6, 59), null, undefined), "dark");
});
test("AutoMode.byBrightness: a dark wallpaper gets the dark mode", () => {
    assert.strictEqual(AM.byBrightness(0.2), "dark");
    assert.strictEqual(AM.byBrightness(0.7), "light");
    assert.strictEqual(AM.byBrightness(NaN), "");
    assert.strictEqual(AM.parseMean("0.31234\n"), 0.31234);
    assert.ok(isNaN(AM.parseMean("magick: no decode delegate")));
});
test("parseForecast keeps today's sunrise and sunset", () => {
    const f = W.parseForecast(JSON.stringify({ current: { temperature_2m: 3, apparent_temperature: 1, weather_code: 0, is_day: 1, wind_speed_10m: 5 },
        daily: { time: ["2026-12-10"], sunrise: ["2026-12-10T07:12"], sunset: ["2026-12-10T16:40"], weather_code: [0], temperature_2m_max: [5], temperature_2m_min: [0], precipitation_probability_max: [0] } }));
    assert.strictEqual(f.sunrise, "2026-12-10T07:12");
    assert.strictEqual(f.sunset, "2026-12-10T16:40");
    assert.ok(W.forecastUrl(1, 2, "metric").indexOf("sunrise,sunset") >= 0);
});

// --- XDG user folders (Resimler, Videolar…) ---------------------------------
const UD = load("core/UserDirs.js");
test("user-dirs.dirs gives the localized folders", () => {
    const text = '# comment\nXDG_PICTURES_DIR="$HOME/Resimler"\nXDG_VIDEOS_DIR="$HOME/Videolar"\nXDG_DESKTOP_DIR="$HOME/"\n';
    const d = UD.parse(text, "/home/user");
    assert.strictEqual(d.PICTURES, "/home/user/Resimler");
    assert.strictEqual(d.VIDEOS, "/home/user/Videolar");
    assert.strictEqual(d.DESKTOP, "/home/user");
    assert.strictEqual(UD.parse("", "/h").PICTURES, "/h/Pictures");
    assert.strictEqual(UD.parse('XDG_VIDEOS_DIR="/data/vid"', "/h").VIDEOS, "/data/vid");
});
test("wallpaper folders: the chosen one, then the pictures folder and its Wallpapers", () => {
    assert.deepStrictEqual(plain(UD.folders("/home/user/Pictures/Wallpapers", "/home/user/Resimler")),
        ["/home/user/Pictures/Wallpapers", "/home/user/Resimler/Wallpapers", "/home/user/Resimler"]);
    assert.deepStrictEqual(plain(UD.folders("/home/user/Resimler", "/home/user/Resimler/")),
        ["/home/user/Resimler", "/home/user/Resimler/Wallpapers"]);
});
test("the default English folder follows the user's own", () => {
    assert.strictEqual(UD.localize("~/Videos/Recordings", "~/Videos", "/home/user/Videolar", "/home/user"), "/home/user/Videolar/Recordings");
    assert.strictEqual(UD.localize("~/Pictures/Screenshots", "~/Pictures", "/home/user/Resimler", "/home/user"), "/home/user/Resimler/Screenshots");
    // A folder the user chose stays.
    assert.strictEqual(UD.localize("~/Clips", "~/Videos", "/home/user/Videolar", "/home/user"), "/home/user/Clips");
    assert.strictEqual(UD.localize("/data/rec", "~/Videos", "/home/user/Videolar", "/home/user"), "/data/rec");
});

// --- Alt+Tab switcher ----------------------------------------------------------
const SW = load("core/Switcher.js");
const swClients = JSON.stringify([
    { address: "0xa", mapped: true, hidden: false, workspace: { id: 1 }, monitor: 0, class: "kitty", title: "fish", focusHistoryID: 0, size: [800, 600] },
    { address: "0xb", mapped: true, hidden: false, workspace: { id: 2 }, monitor: 1, class: "firefox", title: "Web", focusHistoryID: 2, size: [1, 1] },
    { address: "0xc", mapped: true, hidden: false, workspace: { id: 1 }, monitor: 0, class: "code", title: "Code", focusHistoryID: 1, size: [1, 1] },
    { address: "0xd", mapped: true, hidden: false, workspace: { id: -98 }, monitor: 0, class: "scratch", focusHistoryID: 3 },
    { address: "0xe", mapped: false, hidden: false, workspace: { id: 1 }, monitor: 0, class: "ghost", focusHistoryID: 4 }
]);
test("switcher lists windows by last use, without special or unmapped ones", () => {
    assert.deepStrictEqual(plain(SW.build(swClients).map(w => w.cls)), ["kitty", "code", "firefox"]);
    assert.deepStrictEqual(plain(SW.build(swClients, { scope: "workspace", workspace: 1 }).map(w => w.cls)), ["kitty", "code"]);
    assert.deepStrictEqual(plain(SW.build(swClients, { scope: "monitor", monitor: 1 }).map(w => w.cls)), ["firefox"]);
    assert.strictEqual(SW.build("junk").length, 0);
});
test("closing a window by address in Lua", () => {
    const HY = load("core/Hypr.js");
    assert.strictEqual(HY.luaDispatch("closewindow address:0x5f2a"), 'hl.dsp.window.close({ window = "address:0x5f2a" })');
    assert.strictEqual(HY.luaDispatch("closewindow address:0x5f2a; os.exit()"), "");
});
test("switcher starts on the previous window and wraps", () => {
    assert.strictEqual(SW.first(3), 1);
    assert.strictEqual(SW.first(1), 0);
    assert.strictEqual(SW.step(2, 3, 1), 0);
    assert.strictEqual(SW.step(0, 3, -1), 2);
    assert.strictEqual(SW.step(0, 0, 1), 0);
    assert.ok(SW.sameAddress("0xABC", "abc"));
    assert.ok(!SW.sameAddress("", ""));
});

// --- Graphics driver status -------------------------------------------------
const DS = load("core/DriverStatus.js");
test("lockdown mode is the bracketed choice", () => {
    assert.strictEqual(DS.lockdownMode("none [integrity] confidentiality"), "integrity");
    assert.strictEqual(DS.lockdownMode(""), "none");
});
test("an NVIDIA card refused by lockdown is 'blocked'", () => {
    const s = DS.parse("gpu\t0000:01:00.0\t0x10de\t\tGA107 [GeForce RTX 3050]\ncard\tsimple-framebuffer\nlockdown\tintegrity\nsecureboot\t1\nnvidia\t1\nsigner\tDKMS module signing key\nblocked\t1\n");
    assert.strictEqual(s.gpus[0].vendor, "NVIDIA");
    assert.ok(DS.onFallback(s));
    const d = DS.diagnose(s);
    assert.strictEqual(d.state, "blocked");
    assert.ok(DS.isProblem(d.state));
    assert.ok(d.steps.length >= 2);
});
test("driver states: missing, nouveau, ok, fallback", () => {
    assert.strictEqual(DS.diagnose(DS.parse("gpu\ta\t10de\t\tX\ncard\tsimple-framebuffer\nnvidia\t0\n")).state, "missing");
    assert.strictEqual(DS.diagnose(DS.parse("gpu\ta\t10de\tnouveau\tX\ncard\tnouveau\n")).state, "nouveau");
    assert.strictEqual(DS.diagnose(DS.parse("gpu\ta\t10de\tnvidia\tX\ncard\tnvidia\n")).state, "ok");
    assert.strictEqual(DS.diagnose(DS.parse("gpu\ta\t1002\tamdgpu\tX\ncard\tamdgpu\ncard\tsimple-framebuffer\n")).state, "ok");
    assert.strictEqual(DS.diagnose(DS.parse("gpu\ta\t8086\t\tX\ncard\tsimpledrm\n")).state, "fallback");
    assert.strictEqual(DS.diagnose(DS.parse("gpu\ta\t10de\t\tX\ncard\tsimple-framebuffer\nnvidia\t1\nlockdown\tnone\n")).state, "fallback");
    assert.ok(!DS.isProblem("nouveau"));
});

test("no driver step loads a module by hand while the desktop runs (that froze the screen)", () => {
    const cases = [
        "gpu\ta\t10de\t\tX\ncard\tsimple-framebuffer\nnvidia\t1\nlockdown\tintegrity\nblocked\t1\n",
        "gpu\ta\t10de\t\tX\ncard\tsimple-framebuffer\nnvidia\t1\nlockdown\tnone\n",
        "gpu\ta\t10de\t\tX\ncard\tsimple-framebuffer\nnvidia\t0\n"
    ];
    for (const c of cases)
        for (const step of DS.diagnose(DS.parse(c)).steps)
            assert.ok(!/modprobe|insmod/.test(step), step);
});

// --- Lyrics -----------------------------------------------------------------
const LY = load("core/Lyrics.js");
test("LRC lines with several stamps, fractions and an offset", () => {
    const l = LY.parseLrc("[ar:M83]\n[offset:+500]\n[00:01.50]First\n[00:10][00:20.25]Chorus\n[00:05:5]Third\nno stamp\n");
    assert.deepStrictEqual(plain(l.map(x => x.text)), ["First", "Third", "Chorus", "Chorus"]);
    assert.ok(Math.abs(l[0].time - 1.0) < 1e-9);
    assert.ok(Math.abs(l[1].time - 5.0) < 1e-9);
    assert.ok(Math.abs(l[3].time - 19.75) < 1e-9);
});
test("the line at a position", () => {
    const l = LY.parseLrc("[00:01]a\n[00:05]b\n[00:09]c\n");
    assert.strictEqual(LY.lineAt(l, 0.5), -1);
    assert.strictEqual(LY.lineAt(l, 5), 1);
    assert.strictEqual(LY.lineAt(l, 100), 2);
    assert.strictEqual(LY.lineAt([], 3), -1);
});
test("lrclib answers, urls, cache keys and sidecar files", () => {
    const r = LY.fromLrclib(JSON.stringify({ syncedLyrics: "[00:02]hi", plainLyrics: "hi", instrumental: false }));
    assert.strictEqual(r.lines.length, 1);
    assert.strictEqual(LY.fromLrclib("<html>").lines.length, 0);
    assert.strictEqual(LY.fromLrclib("null").plain, "");
    const u = LY.lrclibUrl("Barış Manço", "Dağlar & Dağlar", "", 243.4);
    assert.ok(u.indexOf("track_name=Da%C4%9Flar%20%26%20Da%C4%9Flar") > 0 && u.endsWith("duration=243"));
    assert.strictEqual(LY.cacheKey("Barış Manço", "Dağlar Dağlar!"), "barış_manço_dağlar_dağlar");
    assert.strictEqual(LY.sidecar("file:///music/a%20b.flac"), "/music/a b.lrc");
    assert.strictEqual(LY.sidecar("https://x/y.mp3"), "");
});

// --- Timer / Pomodoro -------------------------------------------------------
const TI = load("core/Timer.js");
test("durations in several spellings", () => {
    assert.strictEqual(TI.parse("10"), 600);
    assert.strictEqual(TI.parse("90s"), 90);
    assert.strictEqual(TI.parse("1h30"), 5400);
    assert.strictEqual(TI.parse("1h 30m"), 5400);
    assert.strictEqual(TI.parse("2 dk"), 120);
    assert.strictEqual(TI.parse("5:00"), 300);
    assert.strictEqual(TI.parse("1:02:03"), 3723);
    assert.strictEqual(TI.parse("1:75"), 0);
    assert.strictEqual(TI.parse("ten"), 0);
    assert.strictEqual(TI.parse("10x"), 0);
});
test("time format and pomodoro rounds", () => {
    assert.strictEqual(TI.format(75), "1:15");
    assert.strictEqual(TI.format(3725), "1:02:05");
    assert.strictEqual(TI.format(-3), "0:00");
    const cfg = { work: 25, shortBreak: 5, longBreak: 15, every: 2 };
    let p = TI.next("work", 0, cfg);
    assert.deepStrictEqual(plain(p), { phase: "short", done: 1, seconds: 300 });
    p = TI.next("short", 1, cfg);
    assert.deepStrictEqual(plain(p), { phase: "work", done: 1, seconds: 1500 });
    p = TI.next("work", 1, cfg);
    assert.strictEqual(p.phase, "long");
    assert.strictEqual(TI.progress(25, 100), 0.75);
});

test("launcher: 'timer 10m' is the timer mode", () => {
    const LMx = load("core/LauncherModes.js");
    assert.deepStrictEqual(plain(LMx.mode("timer 10m")), { kind: "timer", text: "10m" });
    assert.deepStrictEqual(plain(LMx.mode("Zamanlayıcı 5")), { kind: "timer", text: "5" });
    assert.deepStrictEqual(plain(LMx.mode("timer")), { kind: "timer", text: "" });
    assert.strictEqual(LMx.mode("timeshift").kind, "apps");
});

// --- Phone (KDE Connect) ----------------------------------------------------
const PH = load("core/Phone.js");
test("phone devices: reachable paired first, battery read", () => {
    const r = PH.parse("dev\tbbb\tOld tablet\t1\t0\t-1\t0\ndev\taaa_1\tPixel 7\t1\t1\t85\t1\ndev\tbad id!\tX\t1\t1\t5\t0\n");
    assert.ok(r.available);
    assert.deepStrictEqual(plain(r.devices.map(d => d.id)), ["aaa_1", "bbb"]);
    assert.strictEqual(r.devices[0].charge, 85);
    assert.ok(r.devices[0].charging);
    assert.strictEqual(r.devices[1].charge, -1);
    assert.strictEqual(PH.pick(r.devices, "aaa_1").id, "aaa_1");
    // A chosen device that is offline gives way to the one that is connected.
    assert.strictEqual(PH.pick(r.devices, "bbb").id, "aaa_1");
    assert.strictEqual(PH.pick(r.devices.filter(d => d.id === "bbb"), "bbb").id, "bbb");
    assert.strictEqual(PH.pick(r.devices, "gone").id, "aaa_1");
    assert.strictEqual(PH.pick([], ""), null);
    assert.ok(!PH.parse("nodaemon\n").available);
    assert.strictEqual(PH.batteryIcon(-1, false), "smartphone");
    assert.strictEqual(PH.batteryIcon(50, true), "battery_charging_full");
});
test("phone check: the first cause of a missing phone is named", () => {
    const ok = "check\tcli\t1\ncheck\tdaemon\t1\ncheck\tudp\tkdeconnectd\ncheck\tfirewall\tnone\ncheck\taddress\t192.168.1.20\ncheck\tiface\twlan0\n";
    const h = PH.parseCheck(ok);
    assert.ok(h.known && h.cli && h.daemon);
    assert.strictEqual(h.address, "192.168.1.20");
    const phone = [{ id: "a", reachable: true, paired: true }];
    // Nothing known yet: no message.
    assert.strictEqual(PH.problem(PH.parseCheck(""), []), "");
    assert.strictEqual(PH.problem(PH.parseCheck("check\tcli\t0\n"), []), "missing");
    assert.strictEqual(PH.problem(PH.parseCheck(ok.replace("daemon\t1", "daemon\t0")), []), "nodaemon");
    const busy = PH.parseCheck(ok.replace("udp\tkdeconnectd", "udp\tgjs"));
    assert.strictEqual(PH.problem(busy, phone), "port");
    assert.strictEqual(PH.portOwner(busy), "gjs");
    assert.strictEqual(PH.portOwner(PH.parseCheck(ok.replace("udp\tkdeconnectd", "udp\tnone"))), "");
    // ss missing: the port is not judged.
    assert.strictEqual(PH.problem(PH.parseCheck(ok.replace("check\tudp\tkdeconnectd\n", "")), []), "network");
    assert.strictEqual(PH.problem(h, []), "network");
    assert.strictEqual(PH.problem(h, phone), "");
    assert.strictEqual(PH.problem(PH.parseCheck(ok.replace("iface\twlan0", "iface\twg0-mullvad")), []), "vpn");
    const fw = PH.parseCheck(ok.replace("firewall\tnone", "firewall\tufw"));
    assert.strictEqual(PH.problem(fw, []), "firewall");
    // A phone that gets through: the firewall lets it.
    assert.strictEqual(PH.problem(fw, phone), "");
    assert.ok(PH.firewallCommand("ufw").includes("1714:1764/udp"));
    assert.ok(PH.firewallCommand("firewalld").includes("kdeconnect"));
    assert.strictEqual(PH.firewallCommand("none"), "");
    // Odd values are dropped, never shown or put in a command.
    const odd = PH.parseCheck("check\tfirewall\trm -rf\ncheck\taddress\t1.2.3.4; reboot\n");
    assert.strictEqual(odd.firewall, "none");
    assert.strictEqual(odd.address, "");
});

// --- Hyprland extras: gestures, window rules, zoom ---------------------------
const HX = load("core/HyprExtras.js");
test("gestures are checked and deduplicated", () => {
    const g = HX.cleanGestures([
        { fingers: 3, direction: "horizontal", action: "workspace" },
        { fingers: 3, direction: "up", action: "workspace" },
        { fingers: 3, direction: "up", action: "overview" },
        { fingers: 3, direction: "up", action: "launcher" },
        { fingers: 9, direction: "down", action: "overview" },
        { fingers: 4, direction: "down", action: "rm -rf" }
    ]);
    assert.deepStrictEqual(plain(g.map(x => x.fingers + x.direction + x.action)), ["3horizontalworkspace", "3upoverview"]);
});
test("window rules: an exact app match, odd input dropped", () => {
    const r = HX.cleanRules([
        { app: "org.gnome.Nautilus", workspace: 3, silent: true },
        { app: "firefox", float: true, pin: true, opacity: 0.9 },
        { app: "bad\"; os.exit()", workspace: 2 },
        { app: "nothing-set" },
        { app: "kitty", pin: true, workspace: 2 }
    ]);
    assert.strictEqual(r.length, 3);
    assert.strictEqual(HX.exact("org.gnome.Nautilus"), "^(org\\.gnome\\.Nautilus)$");
    assert.ok(!r[2].pin, "pin needs float");
    const lua = HX.luaData({ gestures: [{ fingers: 3, direction: "up", action: "overview" }], rules: r, zoom: 2 });
    assert.ok(lua.indexOf('{ fingers = 3, direction = "up", action = "overview" }') > 0);
    assert.ok(lua.indexOf('class = "^(org\\\\.gnome\\\\.Nautilus)$", workspace = 3, silent = true') > 0, lua);
    assert.ok(lua.indexOf("zoom = 2,") > 0);
    const conf = HX.confBatch({ gestures: [{ fingers: 4, direction: "down", action: "close" }], rules: r, zoom: 1 });
    assert.ok(conf.indexOf("keyword gesture 4,down,dispatcher,killactive") >= 0);
    assert.ok(conf.indexOf("keyword windowrulev2 workspace 3 silent,class:^(org\\.gnome\\.Nautilus)$") >= 0);
    assert.ok(conf.indexOf("keyword windowrulev2 opacity 0.9,class:^(firefox)$") >= 0);
    assert.ok(conf.endsWith("keyword cursor:zoom_factor 1"));
});
test("zoom stays between 1 and 5; open apps listed once", () => {
    assert.strictEqual(HX.cleanZoom(0.5), 1);
    assert.strictEqual(HX.cleanZoom(9), 5);
    assert.strictEqual(HX.cleanZoom("1.5"), 1.5);
    assert.deepStrictEqual(plain(HX.openApps(swClients)), ["code", "firefox", "ghost", "kitty", "scratch"]);
    assert.strictEqual(HX.openApps("x").length, 0);
});

// --- Self update ------------------------------------------------------------
const SU = load("core/SelfUpdate.js");
test("self update states", () => {
    const r = SU.parse("branch main\nhead 0123456789abcdef\nbehind 3\nahead 0\ndirty 0\nlog Add lyrics\nlog Fix dock\n");
    assert.strictEqual(r.behind, 3);
    assert.strictEqual(r.head, "0123456789ab");
    assert.deepStrictEqual(plain(r.log), ["Add lyrics", "Fix dock"]);
    assert.strictEqual(SU.state(r), "available");
    assert.strictEqual(SU.state(SU.parse("behind 0\n")), "up-to-date");
    assert.strictEqual(SU.state(SU.parse("behind 2\ndirty 1\n")), "local-changes");
    assert.strictEqual(SU.state(SU.parse("behind 2\nahead 1\n")), "diverged");
    const e = SU.parse("error not a git checkout\n");
    assert.strictEqual(SU.state(e), "error");
    assert.strictEqual(e.error, "not a git checkout");
});
test("self update: what installs by itself, and its notification", () => {
    const avail = SU.parse("behind 2\nahead 0\ndirty 0\n");
    assert.ok(SU.autoApply(avail, true));
    assert.ok(!SU.autoApply(avail, false));
    assert.ok(!SU.autoApply(SU.parse("behind 2\ndirty 1\n"), true));
    assert.ok(!SU.autoApply(SU.parse("behind 2\nahead 1\n"), true));
    assert.ok(!SU.autoApply(SU.parse("error no upstream branch\n"), true));
    assert.ok(!SU.autoApply(SU.parse("behind 0\n"), true));
    assert.strictEqual(SU.appliedBody("a..b", ["One", "Two"]), "· One\n· Two");
    assert.strictEqual(SU.appliedBody("a..b", ["1", "2", "3", "4", "5"]), "· 1\n· 2\n· 3\n+2");
    assert.strictEqual(SU.appliedBody("a..b", []), "");
});

// ---- Processes (core/Processes.js) ---------------------------------------
const PRC = tryLoad("core/Processes.js");
test("Processes.js loads", () => assert.ok(!PRC.__error, PRC.__error));
test("Processes.parse: a frame from sxm-top.py, cleaned", () => {
    const f = PRC.parse('{"cpu":[{"pid":12,"start":900,"name":"blender","cpu":0.41,"rss":2048,"own":true},{"pid":0,"name":"bad"}],"mem":[{"pid":7,"start":3,"name":"Xorg","cpu":0,"rss":"9","own":false}]}');
    assert.deepStrictEqual(plain(f.cpu), [{ pid: 12, start: 900, name: "blender", cpu: 0.41, rss: 2048, own: true }]);
    assert.deepStrictEqual(plain(f.mem), [{ pid: 7, start: 3, name: "Xorg", cpu: 0, rss: 9, own: false }]);
    assert.strictEqual(PRC.parse("not json"), null);
    assert.strictEqual(PRC.parse('{"cpu":[]}'), null);
});
test("Processes.same / present: a reused pid is another process", () => {
    const a = { pid: 5, start: 100 };
    assert.ok(PRC.same(a, { pid: 5, start: 100 }));
    assert.ok(!PRC.same(a, { pid: 5, start: 101 }));
    assert.ok(!PRC.same(a, null));
    const frame = { cpu: [{ pid: 9, start: 1 }], mem: [{ pid: 5, start: 100 }] };
    assert.ok(PRC.present(frame, a));
    assert.ok(!PRC.present(frame, { pid: 5, start: 7 }));
});
test("Processes.endMessage: the kill helper's exit codes", () => {
    assert.strictEqual(PRC.endMessage(0), "");
    assert.strictEqual(PRC.endMessage(2), "That process has already ended");
    assert.strictEqual(PRC.endMessage(3), "That process belongs to another user");
    assert.strictEqual(PRC.endMessage(1), "Couldn't end that process");
});

// ---- Quiet hours (core/QuietHours.js) -------------------------------------
const QH = tryLoad("core/QuietHours.js");
test("QuietHours.js loads", () => assert.ok(!QH.__error, QH.__error));
test("QuietHours.parse / format: HH:MM, also 7.05, else -1", () => {
    assert.strictEqual(QH.parse("22:00"), 1320);
    assert.strictEqual(QH.parse(" 7.05 "), 425);
    assert.strictEqual(QH.parse("24:00"), -1);
    assert.strictEqual(QH.parse("7"), -1);
    assert.strictEqual(QH.parse(undefined), -1);
    assert.strictEqual(QH.format(425), "07:05");
});
test("QuietHours.inside: same day, past midnight, empty window", () => {
    assert.ok(QH.inside(13 * 60, 12 * 60, 14 * 60));
    assert.ok(!QH.inside(14 * 60, 12 * 60, 14 * 60));
    assert.ok(QH.inside(23 * 60, 22 * 60, 7 * 60));
    assert.ok(QH.inside(3 * 60, 22 * 60, 7 * 60));
    assert.ok(!QH.inside(7 * 60, 22 * 60, 7 * 60));
    assert.ok(!QH.inside(12 * 60, 22 * 60, 7 * 60));
    assert.ok(!QH.inside(600, 600, 600));
    assert.ok(!QH.inside(600, -1, 700));
});
test("QuietHours.step: only the edges act", () => {
    assert.strictEqual(QH.step(false, true), "on");
    assert.strictEqual(QH.step(true, false), "off");
    assert.strictEqual(QH.step(true, true), "");
    assert.strictEqual(QH.step(false, false), "");
});

// ---- Backoff (core/Backoff.js) --------------------------------------------
const BO = tryLoad("core/Backoff.js");
test("Backoff.js loads", () => assert.ok(!BO.__error, BO.__error));
test("Backoff.delay: 1 s, 2 s, 4 s ... capped", () => {
    assert.deepStrictEqual([0, 1, 2, 3].map(n => BO.delay(n, 60000)), [1000, 2000, 4000, 8000]);
    assert.strictEqual(BO.delay(10, 60000), 60000);
    assert.strictEqual(BO.delay(99, 300000), 300000);
    assert.strictEqual(BO.delay(-3, 0), 1000);
});
test("Backoff.healthy: a long enough run resets the waiting", () => {
    assert.ok(BO.healthy(0, 30000, 30000));
    assert.ok(!BO.healthy(0, 29999, 30000));
    assert.ok(BO.healthy(0, 30000));
});

// ---- Idle (core/Idle.js) ----------------------------------------------------
const ID = tryLoad("core/Idle.js");
test("Idle.js loads", () => assert.ok(!ID.__error, ID.__error));
test("Idle.minutes: whole minutes up to 4 h, anything else is never", () => {
    assert.strictEqual(ID.minutes(10), 10);
    assert.strictEqual(ID.minutes("15"), 15);
    assert.strictEqual(ID.minutes(2.6), 3);
    assert.deepStrictEqual([0, -5, 241, "x", null, undefined, NaN].map(ID.minutes), [0, 0, 0, 0, 0, 0, 0]);
});
test("Idle.choices keeps a hand-set value and sorts", () => {
    assert.strictEqual(ID.choices(10).slice(0, 4).join(), "0,1,2,3");
    assert.ok(ID.choices(7).includes("7"));
    assert.strictEqual(ID.choices(7).indexOf("7"), ID.choices(7).indexOf("5") + 1);
    assert.strictEqual(ID.choices(10).filter(v => v === "10").length, 1);
});
test("Idle.steps: only the ones that are on, earliest first", () => {
    assert.strictEqual(ID.steps(10, 5, 0).map(s => s.action).join(), "screenOff,lock");
    assert.strictEqual(ID.steps(0, 0, 0).length, 0);
});
test("Idle.maySuspend: a time, and battery unless plugged in is allowed", () => {
    assert.ok(ID.maySuspend(30, true, false));
    assert.ok(!ID.maySuspend(30, false, false));
    assert.ok(ID.maySuspend(30, false, true));
    assert.ok(!ID.maySuspend(0, true, true));
});
test("Hypr.luaDispatch maps dpms on and off", () => {
    assert.strictEqual(HY.luaDispatch("dpms off"), 'hl.dsp.dpms({ action = "off" })');
    assert.strictEqual(HY.luaDispatch("dpms on"), 'hl.dsp.dpms({ action = "on" })');
    assert.strictEqual(HY.luaDispatch("dpms toggle; os.exit()"), "");
});

// ---- Bluetooth battery (core/BtBattery.js) ----------------------------------
const BB = tryLoad("core/BtBattery.js");
test("BtBattery.js loads", () => assert.ok(!BB.__error, BB.__error));
test("BtBattery.percent: whole percent, -1 without a level", () => {
    assert.strictEqual(BB.percent({ batteryAvailable: true, battery: 0.804 }), 80);
    assert.strictEqual(BB.percent({ batteryAvailable: true, battery: 1.3 }), 100);
    assert.strictEqual(BB.percent({ batteryAvailable: false, battery: 0.5 }), -1);
    assert.strictEqual(BB.percent(null), -1);
});
test("BtBattery.warn: once at 20%, once more at 10%", () => {
    assert.strictEqual(BB.warn(0, 80), 0);
    assert.strictEqual(BB.warn(0, 20), 1);
    assert.strictEqual(BB.warn(1, 15), 0);
    assert.strictEqual(BB.warn(1, 10), 2);
    assert.strictEqual(BB.warn(2, 5), 0);
    assert.strictEqual(BB.warn(undefined, 9), 2);
    assert.strictEqual(BB.warn(0, -1), 0);
});
test("BtBattery.withLevel and lowest", () => {
    assert.strictEqual(BB.withLevel("Buds", 42), "Buds (42%)");
    assert.strictEqual(BB.withLevel("Mouse", -1), "Mouse");
    assert.strictEqual(BB.lowest([{ batteryAvailable: true, battery: 0.5 }, { batteryAvailable: false }, { batteryAvailable: true, battery: 0.3 }]), 30);
    assert.strictEqual(BB.lowest([]), -1);
});

test("Wallpaper.safePath: full paths only", () => {
    assert.strictEqual(WP.safePath("/home/e/sea.jpg", "/home/e"), "/home/e/sea.jpg");
    assert.strictEqual(WP.safePath("~/Pictures/a b.png", "/home/e/"), "/home/e/Pictures/a b.png");
    assert.strictEqual(WP.safePath("file:///home/e/sea%20view.jpg", "/home/e"), "/home/e/sea view.jpg");
    for (const bad of ["sea.jpg", "-o", "--help", "~", "~/x.jpg\n/etc", "", null, "file://%E0%A4%A"])
        assert.strictEqual(WP.safePath(bad, "/home/e"), "", String(bad));
    assert.strictEqual(WP.safePath("~/x.jpg", ""), "");
});

test("BrightnessParse.ddcNote says why no monitor was reached", () => {
    assert.strictEqual(BR.ddcNote("#detect\n#ddcnote noi2c\n#backlight\n"), "noi2c");
    assert.strictEqual(BR.ddcNote("#detect\n#ddcnote noddcutil\n"), "noddcutil");
    assert.strictEqual(BR.ddcNote("#detect\n#ddcnote whatever\n"), "");
    assert.strictEqual(BR.ddcNote("#detect\nDisplay 1\n#backlight\n"), "");
    // A note doesn't hide monitors.
    assert.strictEqual(BR.parse("#detect\n#ddcnote noperm\n#backlight\nintel_backlight,backlight,100,50%,200\n").length, 1);
});

// ---- Perf (core/Perf.js) ----------------------------------------------------
const PF = tryLoad("core/Perf.js");
test("Perf.js loads", () => assert.ok(!PF.__error, PF.__error));
test("Perf.profile falls back to balanced", () => {
    assert.strictEqual(PF.profile("low"), "low");
    assert.strictEqual(PF.profile("fast"), "fast");
    assert.strictEqual(PF.profile("turbo"), "balanced");
    assert.strictEqual(PF.profile(undefined), "balanced");
});
test("Perf.keepMs: profile, or a hand-set number of seconds up to an hour", () => {
    assert.strictEqual(PF.keepMs("fast", 0), 300000);
    assert.strictEqual(PF.keepMs("balanced", 0), 60000);
    assert.strictEqual(PF.keepMs("low", 0), 10000);
    assert.strictEqual(PF.keepMs("low", 30), 30000);
    assert.strictEqual(PF.keepMs("fast", 99999), 3600000);
    assert.strictEqual(PF.keepMs("fast", "x"), 300000);
    assert.strictEqual(PF.keepMs("fast", -5), 300000);
});
test("Perf.keepChoices keeps a hand-set value", () => {
    assert.strictEqual(PF.keepChoices(0).join(","), "0,10,30,60,300,900");
    assert.strictEqual(PF.keepChoices(45).join(","), "0,10,30,45,60,300,900");
    assert.strictEqual(PF.keepChoices(5000).join(","), "0,10,30,60,300,900");
});
test("Perf.preload: low builds nothing ahead, fast builds everything", () => {
    assert.strictEqual(PF.preload("low"), false);
    assert.strictEqual(PF.preload("balanced"), true);
    assert.strictEqual(PF.preloadRare("balanced"), false);
    assert.strictEqual(PF.preloadRare("fast"), true);
    assert.strictEqual(PF.pollScale(true), 2);
    assert.strictEqual(PF.pollScale(false), 1);
});
test("Perf.field and mb read /proc/self/status", () => {
    const status = "Name:\tquickshell\nVmRSS:\t  204800 kB\nRssAnon:\t 1000 kB\n";
    assert.strictEqual(PF.field(status, "VmRSS"), 204800);
    assert.strictEqual(PF.field(status, "Pss"), -1);
    assert.strictEqual(PF.field("Pss:   51200 kB\n", "Pss"), 51200);
    assert.strictEqual(PF.mb(204800), "200 MB");
    assert.strictEqual(PF.mb(1536), "1.5 MB");
    assert.strictEqual(PF.mb(10240), "10 MB");
    assert.strictEqual(PF.mb(-1), "");
});

// ---- Fonts (core/Fonts.js) -------------------------------------------------
const FO = tryLoad("core/Fonts.js");
test("Fonts.js loads", () => assert.ok(!FO.__error, FO.__error));
test("Fonts.missing: case-blind, in order, no blanks or repeats", () => {
    assert.strictEqual(FO.missing(["inter", "Noto Sans"], ["Inter", "Material Symbols Rounded", "", "Material Symbols Rounded"]).join("|"), "Material Symbols Rounded");
    assert.strictEqual(FO.missing([], ["Inter"]).join("|"), "Inter");
    assert.strictEqual(FO.missing(null, null).length, 0);
});
test("Fonts.packageFor: the Arch package for the default fonts", () => {
    assert.strictEqual(FO.packageFor("Material Symbols Outlined"), "ttf-material-symbols-variable-git");
    assert.strictEqual(FO.packageFor("Inter"), "inter-font");
    assert.strictEqual(FO.packageFor("Comic Sans"), "");
});

// ---- Units (core/Units.js) --------------------------------------------------
const UN = tryLoad("core/Units.js");
test("Units.js loads", () => assert.ok(!UN.__error, UN.__error));
test("Units.convert: length, weight, data, time, temperature", () => {
    assert.strictEqual(UN.convert("10 km to mi").text, "6.21371 mi");
    assert.strictEqual(UN.convert("5 kg lb").text, "11.0231 lb");
    assert.strictEqual(UN.convert("1.5 gb mb").text, "1500 MB");
    assert.strictEqual(UN.convert("90 min h").text, "1.5 h");
    assert.strictEqual(UN.convert("100 c f").text, "212 °F");
    assert.strictEqual(UN.convert("32 f to c").text, "0 °C");
    assert.strictEqual(UN.convert("0 c k").label, "0 °C = 273.15 K");
});
test("Units.convert: Turkish units and a comma decimal", () => {
    assert.strictEqual(UN.convert("3 saat dk").text, "180 min");
    assert.strictEqual(UN.convert("2,5 km m").text, "2500 m");
});
test("Units.convert: not a conversion", () => {
    assert.strictEqual(UN.convert("hello world"), null);
    assert.strictEqual(UN.convert("10 km kg"), null);
    assert.strictEqual(UN.convert("10 km km"), null);
    assert.strictEqual(UN.convert("firefox"), null);
});

// ---- Notification rules (core/NotifyRules.js) --------------------------------
const NR = tryLoad("core/NotifyRules.js");
test("NotifyRules.js loads", () => assert.ok(!NR.__error, NR.__error));
test("NotifyRules.ruleFor: a rule, else muted counts as silent, else normal", () => {
    assert.strictEqual(NR.ruleFor({ Discord: "important" }, ["Discord"], "Discord"), "important");
    assert.strictEqual(NR.ruleFor({}, ["Steam"], "Steam"), "silent");
    assert.strictEqual(NR.ruleFor({ X: "bogus" }, [], "X"), "normal");
    assert.strictEqual(NR.ruleFor(null, null, "Y"), "normal");
});
test("NotifyRules.decide: what each rule does, with and without Do not disturb", () => {
    const d = (r, c, n) => { const o = NR.decide(r, c, n); return [o.keep, o.unread, o.popup].join(","); };
    assert.strictEqual(d("normal", false, false), "true,true,true");
    assert.strictEqual(d("normal", false, true), "true,true,false");
    assert.strictEqual(d("normal", true, true), "true,true,true");
    assert.strictEqual(d("important", false, true), "true,true,true");
    assert.strictEqual(d("silent", true, false), "true,false,false");
    assert.strictEqual(d("hide", true, false), "false,false,false");
});
test("NotifyRules.withRule: normal removes the entry", () => {
    assert.strictEqual(JSON.stringify(NR.withRule({ A: "hide" }, "B", "silent")), '{"A":"hide","B":"silent"}');
    assert.strictEqual(JSON.stringify(NR.withRule({ A: "hide" }, "A", "normal")), "{}");
});
test("NotifyRules.apps: ruled first, then seen, each once", () => {
    assert.strictEqual(NR.apps({ Zoom: "hide" }, ["Steam"], ["Firefox", "Steam", "", "Discord"]).join("|"), "Steam|Zoom|Discord|Firefox");
});

test("LauncherModes.filter: every word, title matches first", () => {
    const items = [{ t: "Firefox", a: "org.mozilla" }, { t: "Notes", a: "firefox-notes" }, { t: "Kitty", a: "kitty" }];
    assert.strictEqual(LM.filter(items, "fire", ["t", "a"]).map(i => i.t).join("|"), "Firefox|Notes");
    assert.strictEqual(LM.filter(items, "notes fire", ["t", "a"]).map(i => i.t).join("|"), "Notes");
    assert.strictEqual(LM.filter(items, "", ["t"]).length, 3);
});
test("Keybinds.caps and guide: keycaps, groups, search", () => {
    assert.strictEqual(KB.caps("SUPER + SHIFT + S").join(" "), "Super Shift S");
    assert.strictEqual(KB.caps("SUPER + SLASH").join(" "), "Super /");
    const list = KB.effective({}, [{ keys: "SUPER + B", action: "exec", arg: "firefox" }]);
    const all = KB.guide(list, "", null);
    assert.strictEqual(all.map(g => g.id).join(","), "shell,windows,screen,system,own,launcher");
    const hits = KB.guide(list, "screenshot", null);
    assert.strictEqual(hits.length, 1);
    assert.strictEqual(hits[0].items.length, 3);
    assert.strictEqual(KB.guide(list, "firefox", null)[0].items[0].label, "Run a command: firefox");
    // A key turned off is not listed.
    assert.ok(!JSON.stringify(KB.guide(KB.effective({ lock: "" }, []), "lock", null)).includes('"Lock"'));
});

// ---- Motion (core/Motion.js) ------------------------------------------------
const MO = tryLoad("core/Motion.js");
test("Motion.js loads", () => assert.ok(!MO.__error, MO.__error));
test("Motion.popupShape: popup style sets the slide and the starting size", () => {
    assert.deepStrictEqual(plain(MO.popupShape("auto", 18, 0.95)), { travel: 18, scale: 0.95 });
    assert.deepStrictEqual(plain(MO.popupShape("slide", 18, 0.95)), { travel: 32, scale: 1 });
    assert.deepStrictEqual(plain(MO.popupShape("zoom", 18, 0.95)), { travel: 0, scale: 0.85 });
    assert.deepStrictEqual(plain(MO.popupShape("zoom", 18, 0.6)), { travel: 0, scale: 0.6 });
    assert.deepStrictEqual(plain(MO.popupShape("fade", 18, 0.95)), { travel: 0, scale: 1 });
    assert.deepStrictEqual(plain(MO.popupShape("nope", 10, 0.9)), { travel: 10, scale: 0.9 });
});
test("Motion.effective: reduce motion turns it off, power saving keeps it calm", () => {
    assert.strictEqual(MO.effective("lively", false, false), "lively");
    assert.strictEqual(MO.effective("lively", true, false), "off");
    assert.strictEqual(MO.effective("lively", false, true), "calm");
    assert.strictEqual(MO.effective("off", false, true), "off");
    assert.strictEqual(MO.effective("bouncy", false, false), "standard");
});
test("Motion.ms: profile and speed scale durations; off and 0 mean none", () => {
    assert.strictEqual(MO.ms(300, "standard", 1, 1), 300);
    assert.strictEqual(MO.ms(300, "standard", 2, 1), 150);
    assert.strictEqual(MO.ms(300, "calm", 1, 1), 240);
    assert.strictEqual(MO.ms(300, "lively", 1, 1), 345);
    assert.strictEqual(MO.ms(300, "off", 1, 1), 0);
    assert.strictEqual(MO.ms(300, "standard", 0, 1), 0);
    assert.strictEqual(MO.ms(300, "standard", 1, 4), 1200);
});
test("Motion: leaving is quicker, lively springs in, travel follows the profile", () => {
    assert.strictEqual(MO.exitMs(300), 210);
    assert.strictEqual(MO.enterCurve("lively").join(), MO.CURVES.spring.join());
    assert.strictEqual(MO.enterCurve("calm").join(), MO.CURVES.emphasizedDecel.join());
    assert.strictEqual(MO.travel("calm", 24), 12);
    assert.strictEqual(MO.travel("off", 24), 0);
    for (const k in MO.CURVES)
        assert.strictEqual(MO.CURVES[k].length, 6, k);
});
test("Motion: popup look along the way", () => {
    assert.strictEqual(MO.opacityAt(0), 0);
    assert.strictEqual(MO.opacityAt(1), 1);
    assert.strictEqual(MO.opacityAt(1.1), 1);
    assert.strictEqual(MO.scaleAt(0, 0.94), 0.94);
    assert.strictEqual(MO.scaleAt(1, 0.94), 1);
    assert.strictEqual(MO.offsetAt(0, "top", 20).y, -20);
    assert.strictEqual(MO.offsetAt(0, "bottom", 20).y, 20);
    assert.strictEqual(MO.offsetAt(0.5, "right", 20).x, 10);
    assert.strictEqual(MO.offsetAt(1, "left", 20).x, 0);
    assert.strictEqual(MO.offsetAt(0, "center", 20).y, 0);
});
test("no hand-picked Out/In easing in modules and components (use Theme.anim curves)", () => {
    const fs = require("fs"), path = require("path");
    const bad = [];
    const walk = d => {
        for (const e of fs.readdirSync(d, { withFileTypes: true })) {
            const f = path.join(d, e.name);
            if (e.isDirectory()) {
                if (f.endsWith(path.join("components", "mascot")) || f.endsWith(path.join("components", "identity")))
                    continue;
                walk(f);
            } else if (f.endsWith(".qml")) {
                fs.readFileSync(f, "utf8").split("\n").forEach((l, i) => {
                    if (/Easing\.(Out|In)[A-Z]/.test(l) && !/motion-ok/.test(l))
                        bad.push(f + ":" + (i + 1));
                });
            }
        }
    };
    walk(path.join(__dirname, "..", "modules"));
    walk(path.join(__dirname, "..", "components"));
    assert.strictEqual(bad.join(" "), "");
});

// ---- config.json checks (core/ConfigCheck.js) ---------------------------------
const CC = tryLoad("core/ConfigCheck.js");
test("ConfigCheck.js loads", () => assert.ok(!CC.__error, CC.__error));
test("ConfigCheck.check: an object is ok; a typo, an array or null is broken", () => {
    assert.strictEqual(CC.check('{"bar": {"height": 40}}'), "ok");
    assert.strictEqual(CC.check("{}\n"), "ok");
    assert.strictEqual(CC.check(""), "empty");
    assert.strictEqual(CC.check("  \n"), "empty");
    assert.strictEqual(CC.check(undefined), "empty");
    assert.strictEqual(CC.check('{"bar": {"height": 40,}}'), "broken");
    assert.strictEqual(CC.check('{"bar": '), "broken");
    assert.strictEqual(CC.check("[]"), "broken");
    assert.strictEqual(CC.check("null"), "broken");
});
test("ConfigCheck: broken file name and the recovery script", () => {
    assert.strictEqual(CC.brokenName("/c/config.json", new Date(2026, 11, 1, 9, 5, 7)), "/c/config.json.broken-20261201-090507");
    const fs = require("fs"), os = require("os"), path = require("path"), cp = require("child_process");
    const d = fs.mkdtempSync(path.join(os.tmpdir(), "sxm-cc-"));
    const f = path.join(d, "config.json");
    const run = cmd => cp.execFileSync(cmd[0], cmd.slice(1), { encoding: "utf8" }).trim();
    fs.writeFileSync(f, '{"good": 1}');
    run(CC.backupCommand(f));
    assert.strictEqual(fs.readFileSync(f + ".bak", "utf8"), '{"good": 1}');
    fs.writeFileSync(f, '{"good": ');
    assert.strictEqual(run(CC.recoverCommand(f, f + ".broken-x", true)), "restored");
    assert.strictEqual(fs.readFileSync(f, "utf8"), '{"good": 1}');
    assert.strictEqual(fs.readFileSync(f + ".broken-x", "utf8"), '{"good": ');
    // A second time in one run, or no good copy: the settings in use come back.
    assert.strictEqual(run(CC.recoverCommand(f, f + ".broken-y", false)), "defaults");
    fs.rmSync(f + ".bak");
    assert.strictEqual(run(CC.recoverCommand(f, f + ".broken-z", true)), "defaults");
    fs.rmSync(d, { recursive: true });
});

// ---- Wi-Fi connecting (core/NetConnect.js) ------------------------------------
const NC = tryLoad("core/NetConnect.js");
test("NetConnect.js loads", () => assert.ok(!NC.__error, NC.__error));
test("NetConnect.errorKind: nmcli's errors", () => {
    assert.strictEqual(NC.errorKind(""), "");
    assert.strictEqual(NC.errorKind("Error: Connection activation failed: Secrets were required, but not provided.\n"), "password");
    assert.strictEqual(NC.errorKind("Error: 802-11-wireless-security.key-mgmt: property is missing."), "keymgmt");
    assert.strictEqual(NC.errorKind("Error: No network with SSID 'Kafe' found."), "notfound");
    assert.strictEqual(NC.errorKind("Error: Failed to add/activate new connection: Not authorized to control networking."), "denied");
    assert.strictEqual(NC.errorKind("Error: Scanning not allowed immediately following previous scan."), "busy");
    assert.strictEqual(NC.errorKind("Error: Connection activation failed: IP configuration could not be reserved"), "failed");
    assert.strictEqual(NC.errorKind("Error: something new"), "other");
});
test("NetConnect.plan: saved or new, with or without a password", () => {
    const cmds = p => JSON.parse(JSON.stringify(p.map(s => s.cmd.join(" "))));
    assert.deepStrictEqual(cmds(NC.plan("Home", "", true)), ["nmcli connection up id Home"]);
    assert.deepStrictEqual(cmds(NC.plan("Home", "pw", true)), ["nmcli connection modify id Home wifi-sec.psk pw", "nmcli connection up id Home"]);
    assert.deepStrictEqual(cmds(NC.plan("Kafe", "pw", false)), ["nmcli device wifi connect Kafe password pw"]);
    assert.deepStrictEqual(cmds(NC.plan("Kafe", "", false)), ["nmcli device wifi connect Kafe"]);
    // A name with spaces stays one argument.
    assert.deepStrictEqual([...NC.plan("My Net", "", true)[0].cmd], ["nmcli", "connection", "up", "id", "My Net"]);
});
test("NetConnect.retryPlan: a complete profile, WPA3-only gets SAE", () => {
    const r = NC.retryPlan("TT", "pw", "WPA2 WPA3");
    assert.strictEqual(r[0].optional, true);
    assert.deepStrictEqual([...r[1].cmd], ["nmcli", "connection", "add", "type", "wifi", "con-name", "TT", "ssid", "TT", "wifi-sec.key-mgmt", "wpa-psk", "wifi-sec.psk", "pw"]);
    assert.strictEqual(r[2].cmd.join(" "), "nmcli connection up id TT");
    assert.strictEqual(NC.keyMgmt("WPA3"), "sae");
    assert.strictEqual(NC.keyMgmt("WPA1 WPA2"), "wpa-psk");
    assert.strictEqual(NC.keyMgmt(""), "wpa-psk");
});
test("NetConnect.masked hides passwords; enqueue keeps one rescan and the newest connect", () => {
    assert.deepStrictEqual([...NC.masked(["nmcli", "device", "wifi", "connect", "X", "password", "secret"]).slice(-1)], ["••••"]);
    assert.deepStrictEqual([...NC.masked(["nmcli", "connection", "modify", "id", "X", "wifi-sec.psk", "s"]).slice(-1)], ["••••"]);
    let q = NC.enqueue([], { kind: "rescan" });
    q = NC.enqueue(q, { kind: "rescan" });
    q = NC.enqueue(q, { kind: "connect", ssid: "A" });
    q = NC.enqueue(q, { kind: "run" });
    q = NC.enqueue(q, { kind: "connect", ssid: "B" });
    assert.deepStrictEqual([...q.map(a => a.kind + (a.ssid || ""))], ["rescan", "connectB", "run"]);
});

// ---- daily config.json copies (core/ConfigBackups.js) ------------------------
const BK = tryLoad("core/ConfigBackups.js");
test("ConfigBackups: names sort by time and parse back, other files ignored", () => {
    const d = new Date(2026, 11, 12, 9, 3, 5);
    assert.strictEqual(BK.name(d), "config-20261212-090305.json");
    const list = BK.parse(["notes.txt", "config-20261210-180000.json", BK.name(d), "config-2026121-1.json", "config.json.bak", ""].join("\n"));
    assert.deepStrictEqual([...list.map(b => b.name)], ["config-20261212-090305.json", "config-20261210-180000.json"]);
    assert.strictEqual(list[0].day, "20261212");
    assert.ok(BK.safeName("config-20261212-090305.json"));
    assert.ok(!BK.safeName("../config-20261212-090305.json"));
    assert.ok(!BK.safeName("config-20261212-090305.json/../../x"));
});
test("ConfigBackups: one copy a day, the newest ten kept", () => {
    const list = BK.parse(["config-20261212-090305.json", "config-20261211-090305.json"].join("\n"));
    assert.strictEqual(BK.needsDaily(list, new Date(2026, 11, 12, 23, 0, 0)), false);
    assert.strictEqual(BK.needsDaily(list, new Date(2026, 11, 13, 0, 1, 0)), true);
    assert.strictEqual(BK.needsDaily([], new Date()), true);
    const many = BK.parse(Array.from({ length: 13 }, (_, i) => `config-202612${String(i + 1).padStart(2, "0")}-120000.json`).join("\n"));
    assert.deepStrictEqual([...BK.toPrune(many, 10)], ["config-20261203-120000.json", "config-20261202-120000.json", "config-20261201-120000.json"]);
    assert.deepStrictEqual([...BK.toPrune(many.slice(0, 4), 10)], []);
});
test("ConfigBackups: labels say today, yesterday or the date", () => {
    const now = new Date(2026, 11, 12, 10, 0, 0);
    const b = n => BK.parse(n)[0];
    assert.strictEqual(BK.label(b("config-20261212-090305.json"), now), "Today 09:03");
    assert.strictEqual(BK.label(b("config-20261211-213000.json"), now), "Yesterday 21:30");
    assert.strictEqual(BK.label(b("config-20261201-080000.json"), now), "01.12.2026 08:00");
    assert.strictEqual(BK.label(b("config-20261212-090305.json"), now, s => s === "Today %1" ? "Bugün %1" : s), "Bugün 09:03");
    // New Year: yesterday crosses the year.
    assert.strictEqual(BK.label(b("config-20261231-230000.json"), new Date(2027, 0, 1, 1, 0, 0)), "Yesterday 23:00");
});
test("ConfigBackups: the backup script copies, prunes to the newest and lists", () => {
    const os = require("os");
    const cp = require("child_process");
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), "sxm-bk-"));
    const cfg = path.join(dir, "config.json");
    fs.writeFileSync(cfg, '{"theme":{}}');
    const bk = path.join(dir, "backups");
    fs.mkdirSync(bk);
    for (let i = 1; i <= 4; i++)
        fs.writeFileSync(path.join(bk, `config-2026120${i}-120000.json`), "{}");
    fs.writeFileSync(path.join(bk, "keep-me.txt"), "x");
    const c = BK.backupCommand(cfg, bk, "config-20261212-090000.json", 3);
    const out = cp.execFileSync(c[0], c.slice(1), { encoding: "utf8" });
    assert.deepStrictEqual([...BK.parse(out).map(b => b.name)], ["config-20261212-090000.json", "config-20261204-120000.json", "config-20261203-120000.json"]);
    assert.strictEqual(fs.readFileSync(path.join(bk, "config-20261212-090000.json"), "utf8"), '{"theme":{}}');
    assert.ok(fs.existsSync(path.join(bk, "keep-me.txt")));
    // An empty config.json is not copied over the history.
    fs.writeFileSync(cfg, "");
    const c2 = BK.backupCommand(cfg, bk, "config-20261212-100000.json", 3);
    assert.throws(() => cp.execFileSync(c2[0], c2.slice(1), { stdio: "pipe" }));
    fs.rmSync(dir, { recursive: true, force: true });
});

test("ConfigBackups: the Settings window's copy tells changed from same", () => {
    const os = require("os");
    const cp = require("child_process");
    const run = c => cp.execFileSync(c[0], c.slice(1), { encoding: "utf8" }).trim();
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), "sxm-sess-"));
    const cfg = path.join(dir, "config.json");
    const bk = path.join(dir, "backups");
    fs.writeFileSync(cfg, '{"a":1}');
    run(BK.sessionCommand(cfg, bk));
    assert.ok(fs.existsSync(path.join(bk, BK.sessionName())));
    assert.strictEqual(run(BK.changedCommand(cfg, bk)), "same");
    fs.writeFileSync(cfg, '{"a":2}');
    assert.strictEqual(run(BK.changedCommand(cfg, bk)), "changed");
    // Never listed or pruned with the daily copies.
    assert.deepStrictEqual([...BK.parse(fs.readdirSync(bk).join("\n"))], []);
    fs.rmSync(dir, { recursive: true, force: true });
});

// Settings layout rules (the alignment fixes of the shell-polish branch):
// a plain Row of controls hangs a switch or label from the top, a control
// loose in a Section's card sits against its edge, and a Dropdown's `width`
// is ignored inside a RowLayout.
function qmlBlocks(lines) {
    // [{ type, indent, start, end, parent }] from the 4-space qmlformat layout.
    const out = [];
    const stack = [];
    lines.forEach((l, i) => {
        const m = /^(\s*)([A-Z]\w*) \{\s*$/.exec(l);
        const close = /^(\s*)\}\s*$/.exec(l);
        if (m) {
            const b = { type: m[2], indent: m[1].length, start: i, end: -1, parent: stack[stack.length - 1] ?? null };
            out.push(b);
            stack.push(b);
        } else if (close && stack.length && stack[stack.length - 1].indent === close[1].length) {
            stack.pop().end = i;
        }
    });
    return out;
}
test("Settings pages: control rows centre, nothing loose in a card, Dropdown sizes in layouts", () => {
    const dir = path.join(__dirname, "..", "modules", "settings", "pages");
    const problems = [];
    for (const f of fs.readdirSync(dir).filter(f => f.endsWith(".qml"))) {
        const lines = fs.readFileSync(path.join(dir, f), "utf8").split("\n");
        const blocks = qmlBlocks(lines);
        for (const b of blocks) {
            const where = `${f}:${b.start + 1}`;
            const own = lines.slice(b.start + 1, b.end).filter(l => l.length - l.trimStart().length === b.indent + 4);
            const kids = blocks.filter(k => k.parent === b);
            // A Row of one Repeater (swatches, all one size) is fine.
            if (b.type === "Row" && b.parent?.type === "SettingRow" && !(kids.length === 1 && kids[0].type === "Repeater"))
                problems.push(`${where} Row in a SettingRow: use ControlRow`);
            const inCard = b.parent?.type === "Section" || (b.parent?.type === "Repeater" && b.parent.parent?.type === "Section");
            // Full-width lines that place themselves (x: on the row edge) are fine.
            if (inCard && ["TextButton", "Row", "RowLayout"].includes(b.type) && !own.some(l => /^\s*x:/.test(l)))
                problems.push(`${where} ${b.type} loose in a Section: use SectionActions`);
            // Two or more controls straight in a SettingRow lie on top of each other.
            if (b.type === "SettingRow" && kids.filter(k => !["Repeater", "TextMetrics"].includes(k.type)).length > 1)
                problems.push(`${where} several controls in a SettingRow: wrap them in a ControlRow`);
            const inLayout = ["RowLayout", "ControlRow", "ColumnLayout"].includes(b.parent?.type);
            if (inLayout && b.type === "Dropdown") {
                if (own.some(l => /^\s*width:/.test(l)))
                    problems.push(`${where} Dropdown width in a layout: use Layout.preferredWidth`);
            }
        }
    }
    assert.deepStrictEqual(problems, []);
});

test("SettingRow places text and controls without anchors that switch", () => {
    // Swapping top/verticalCenter (or left/right) anchors on a re-stack held
    // both for a moment and overwrote the size: rows of negative height.
    const src = fs.readFileSync(path.join(__dirname, "..", "modules", "settings", "parts", "SettingRow.qml"), "utf8");
    assert.ok(!/anchors\.\w+:\s*root\.stacked/.test(src), "an anchor depends on stacked");
});

// ---- "Reset this page" (core/ConfigReset.js, config/defaults.json) -----------
const RS = tryLoad("core/ConfigReset.js");
test("ConfigReset: puts back only the page's changed settings, never objects", () => {
    const defaults = {
        values: { dock: { size: 48, autoHide: false, pinned: [] }, theme: { colors: { accent: "", primary: "" } } },
        objects: ["dock", "theme", "theme.colors"],
        pages: { dock: ["dock.size", "dock.autoHide", "dock"], appearance: ["theme.colors.accent", "theme.colors.primary"] },
    };
    const config = { dock: { size: 60, autoHide: false, pinned: ["kitty"] }, theme: { colors: { accent: "#dc143c", primary: "" } } };
    const dockObj = config.dock;
    assert.deepStrictEqual([...RS.changed(config, defaults, "dock")], ["dock.size", "dock"]);
    assert.deepStrictEqual([...RS.apply(config, defaults, "dock")], ["dock.size"]);
    assert.strictEqual(config.dock, dockObj, "the object itself is never replaced");
    assert.strictEqual(config.dock.size, 48);
    assert.deepStrictEqual([...config.dock.pinned], ["kitty"], "pinned apps stay");
    assert.deepStrictEqual([...RS.apply(config, defaults, "appearance")], ["theme.colors.accent"]);
    assert.strictEqual(config.theme.colors.accent, "");
    assert.deepStrictEqual([...RS.apply(config, defaults, "nope")], []);
    assert.deepStrictEqual([...RS.changed(config, defaults, "dock")], ["dock"]);
});
test("ConfigReset: lists are copied, missing keys skipped, bad files rejected", () => {
    const defaults = { values: { a: { list: [1, 2] } }, objects: ["a"], pages: { p: ["a.list", "a.gone", "b.x"] } };
    const config = { a: { list: [3] } };
    assert.deepStrictEqual([...RS.apply(config, defaults, "p")], ["a.list"]);
    config.a.list.push(9);
    assert.deepStrictEqual([...defaults.values.a.list], [1, 2], "the defaults are not shared");
    assert.strictEqual(RS.parse("{"), null);
    assert.strictEqual(RS.parse('{"values":{}}'), null);
    assert.ok(RS.parse(JSON.stringify(defaults)));
    assert.deepStrictEqual([...RS.keysFor(null, "p")], []);
});
test("config/defaults.json matches Config.qml and keeps your own things out", () => {
    const cp = require("child_process");
    const r = cp.spawnSync("python3", ["scripts/dev/config-defaults.py", "--check"], { cwd: path.join(__dirname, ".."), encoding: "utf8" });
    if (r.error && r.error.code === "ENOENT")
        return;
    assert.strictEqual(r.status, 0, "run scripts/dev/config-defaults.py: " + (r.stdout || "") + (r.stderr || ""));
    const d = RS.parse(fs.readFileSync(path.join(__dirname, "..", "config", "defaults.json"), "utf8"));
    assert.ok(d);
    const all = [].concat(...Object.values(d.pages));
    for (const own of ["dock.pinned", "windowRules.list", "keybinds.keys", "wallpaper.current", "gestures.list", "phone.device", "launcher.favorites"])
        assert.ok(all.indexOf(own) < 0, own + " must not be reset");
    for (const page of ["keys", "widgets", "about", "account"])
        assert.ok(!d.pages[page], page + " has no page reset");
    for (const key of all)
        assert.ok(RS.lookup(d.values, key.split(".")).found, key + " has a default");
    assert.ok(d.pages.dock && d.pages.dock.length > 0);
});

// ---- paint drips (core/Drip.js) -----------------------------------------------
const DR = tryLoad("core/Drip.js");
test("Drip.path: a closed, symmetric drip of cubics that pools, narrows and ends in a drop", () => {
    const p = DR.path(20, 5, 12, 3);
    assert.match(p, /^M [-\d. ]+( C [-\d. ]+)+ Z$/);
    const nums = p.replace(/[MCZ]/g, " ").trim().split(/\s+/).map(Number);
    assert.ok(nums.every(Number.isFinite));
    const xs = nums.filter((_, i) => i % 2 === 0), ys = nums.filter((_, i) => i % 2 === 1);
    // symmetric around cx
    assert.ok(Math.abs((Math.min(...xs) + Math.max(...xs)) / 2 - 20) < 0.02);
    // starts and ends on the edge, wider there (the pool) than the stem
    assert.strictEqual(ys[0], 0);
    assert.ok(Math.max(...xs) - Math.min(...xs) > 5 * 2);
    // the bottom is the drop: len + 2r
    assert.ok(Math.abs(Math.max(...ys) - DR.height(5, 12, 3)) < 0.02);
    // a drip that has not run yet is still a valid shape
    assert.match(DR.path(10, 4, 0, 1.5), /Z$/);
    assert.ok(DR.width(4, 2) > DR.width(2, 1));
});

test("Cava.barLayout: whole pixels, capped bar width, gaps take the rest", () => {
    const l = CV.barLayout(400, 32, 0.3);
    assert.strictEqual(l.length, 32);
    for (const b of l) {
        assert.strictEqual(b.x, Math.round(b.x));
        assert.ok(b.w >= 1 && b.w === Math.round(b.w));
    }
    assert.ok(l[31].x + l[31].w <= 400 && l[31].x + l[31].w >= 399);
    for (let i = 1; i < l.length; i++)
        assert.ok(l[i].x >= l[i - 1].x + l[i - 1].w, "bars overlap");
    const wide = CV.barLayout(1200, 16, 0.3, 12);
    assert.ok(wide.every(b => b.w <= 13 && b.w >= 11));
    assert.ok(wide[15].x + wide[15].w >= 1199, "spread across the whole width");
    assert.deepStrictEqual([...CV.barLayout(0, 8, 0.3)], []);
    assert.strictEqual(CV.barLayout(10, 20, 0.3).length, 20);
    assert.strictEqual(CV.fitCount(240, 8, 48, 13), 18);
    assert.strictEqual(CV.fitCount(5000, 8, 48, 13), 48);
    assert.strictEqual(CV.fitCount(0, 8, 48, 13), 8);
});

// ---- the cat widget (core/CatPet.js, modules/widgets/cat) ---------------------
const PET = tryLoad("core/CatPet.js");
test("CatPet.mood: petting first, then loading, pointer, night, Do Not Disturb, battery, music, unread", () => {
    const base = { petted: false, loading: false, hovered: false, sleepAtNight: true, hour: 14, dnd: false, batteryPct: -1, charging: false, playing: false, unread: 0 };
    const m = o => PET.mood(Object.assign({}, base, o));
    assert.strictEqual(m({}), "idle");
    assert.strictEqual(m({ petted: true, loading: true, hour: 2 }), "happy");
    assert.strictEqual(m({ loading: true, hovered: true }), "alert");
    assert.strictEqual(m({ hovered: true, hour: 2 }), "curious");
    assert.strictEqual(m({ hour: 23 }), "sleepy");
    assert.strictEqual(m({ hour: 6 }), "sleepy");
    assert.strictEqual(m({ hour: 7 }), "idle");
    assert.strictEqual(m({ hour: 2, sleepAtNight: false }), "idle");
    assert.strictEqual(m({ dnd: true, playing: true }), "sleepy");
    assert.strictEqual(m({ batteryPct: 9 }), "tired");
    assert.strictEqual(m({ batteryPct: 9, charging: true }), "idle");
    assert.strictEqual(m({ playing: true, unread: 3 }), "happy");
    assert.strictEqual(m({ unread: 3 }), "alert");
});
test("CatPet.say, size and timing", () => {
    const t = s => ({ "Meow!": "Miyav!", "%1 notifications": "%1 bildirim" })[s] || s;
    assert.strictEqual(PET.say(1, { unread: 0 }), "Mrr?");
    assert.strictEqual(PET.say(2, { unread: 0 }), "Purr");
    assert.strictEqual(PET.say(5, { unread: 4 }, t), "Miyav!");
    assert.strictEqual(PET.say(3, { unread: 4 }, t), "4 bildirim");
    assert.strictEqual(PET.say(1, { unread: 1 }), "1 notification");
    assert.strictEqual(PET.say(1, { sleeping: true, unread: 2 }), "Zzz…");
    assert.strictEqual(PET.size(180, 200, 100 / 120), 144);
    assert.strictEqual(PET.size(100, 400, 100 / 120), 103);
    assert.strictEqual(PET.size(0, 0, 1), 16);
    assert.ok(PET.nextMove(0) >= 2000 && PET.nextMove(1) <= 8000);
});
test("cat widget: manifest is valid, starts bare, and its settings have Turkish labels", () => {
    const m = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "modules", "widgets", "cat", "manifest.json"), "utf8"));
    assert.deepStrictEqual(plain(WG.validate(m, "9.9.9")), []);
    assert.strictEqual(m.style, "bare");
    const tr = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "i18n", "tr.json"), "utf8"));
    for (const s of m.settings)
        assert.ok(tr[s.label], "no Turkish for " + s.label);
});

console.log(`${passed} passed${process.exitCode ? ", some FAILED" : ""}`);
