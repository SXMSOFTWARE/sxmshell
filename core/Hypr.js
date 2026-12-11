.pragma library

// Hyprland dispatch text. Since Hyprland moved its config to Lua
// (hyprland.lua), dispatch takes a Lua expression such as
// hl.dsp.focus({ workspace = 3 }) instead of the classic "workspace 3".
// The shell keeps writing the classic form and translates it here.

// Classic dispatch -> Lua expression, or "" when it is not one we know.
// Only fixed shapes are accepted, so nothing from outside can end up as Lua.
function luaDispatch(cmd) {
    const s = String(cmd || "").trim();
    let m = /^workspace (\d+)$/.exec(s);
    if (m)
        return "hl.dsp.focus({ workspace = " + Number(m[1]) + " })";
    m = /^workspace ([er][+-]\d+)$/.exec(s);
    if (m)
        return 'hl.dsp.focus({ workspace = "' + m[1] + '" })';
    m = /^focuswindow (address:0x[0-9a-fA-F]+)$/.exec(s);
    if (m)
        return 'hl.dsp.focus({ window = "' + m[1] + '" })';
    m = /^closewindow (address:0x[0-9a-fA-F]+)$/.exec(s);
    if (m)
        return 'hl.dsp.window.close({ window = "' + m[1] + '" })';
    m = /^dpms (on|off)$/.exec(s);
    if (m)
        return 'hl.dsp.dpms({ action = "' + m[1] + '" })';
    if (s === "exit")
        return "hl.dsp.exit()";
    return "";
}

// Move a window to another workspace without following it, by address, in
// one dispatch (Hyprland's Lua hl.dsp.window.move takes window and follow).
function moveWindow(address, workspace, lua) {
    const a = String(address || "");
    const w = typeof workspace === "number" ? workspace : (/^\d+$/.test(String(workspace)) ? Number(workspace) : 0);
    if (!/^0x[0-9a-fA-F]+$/.test(a) || !(w >= 1 && w <= 99))
        return [];
    if (lua)
        return ["hl.dsp.window.move({ workspace = " + w + ', follow = false, window = "address:' + a + '" })'];
    return ["movetoworkspacesilent " + w + ",address:" + a];
}

function dispatchText(cmd, lua) {
    return lua ? luaDispatch(cmd) : String(cmd);
}

// Output of the probe in Compositor.qml: "lua" when hyprland.lua exists.
function isLuaProbe(out) {
    return String(out || "").trim() === "lua";
}

// "#rrggbb" or "#aarrggbb" -> "rgba(rrggbbaa)", "" for anything else.
function hyprColor(hex, alpha) {
    const s = String(hex || "").toLowerCase();
    const m = /^#(?:[0-9a-f]{2})?([0-9a-f]{6})$/.exec(s);
    if (!m)
        return "";
    return "rgba(" + m[1] + (alpha & 0xff).toString(16).padStart(2, "0") + ")";
}

function _num(v) {
    const n = Number(v);
    return isFinite(n) ? n : 0;
}

// Window animation presets (Settings -> Appearance): one curve, and how
// windows, fades, workspaces and layers move with it. "off" = none.
const ANIMATIONS = {
    smooth: { points: [[0.05, 0.9], [0.1, 1.0]], speed: { windows: 5, windowsOut: 4, fade: 5, workspaces: 5, layers: 4 }, style: { windows: "popin 85%", windowsOut: "popin 85%", workspaces: "slide", layers: "fade" } },
    snappy: { points: [[0.2, 1.0], [0.3, 1.0]], speed: { windows: 2.5, windowsOut: 2, fade: 2.5, workspaces: 3, layers: 2 }, style: { windows: "popin 90%", windowsOut: "popin 90%", workspaces: "slide", layers: "fade" } },
    bouncy: { points: [[0.34, 1.56], [0.64, 1.0]], speed: { windows: 6, windowsOut: 4, fade: 5, workspaces: 6, layers: 4 }, style: { windows: "popin 70%", windowsOut: "popin 80%", workspaces: "slidefade 20%", layers: "popin 90%" } }
};

function animationPreset(name) {
    if (name === "off")
        return null;
    const id = ANIMATIONS[name] ? name : "smooth";
    const p = ANIMATIONS[id];
    const curve = "sxm_" + id;
    const leaves = ["windows", "windowsOut", "fade", "workspaces", "layers"];
    return {
        curves: [{ name: curve, points: p.points }],
        animations: leaves.map(l => ({ leaf: l, speed: p.speed[l], curve: curve, style: p.style[l] || "" }))
    };
}

function _luaAnimations(a) {
    const out = ["    animations = { enabled = " + (a.enabled ? "true" : "false") + " },"];
    return out;
}

function _luaPreset(a) {
    if (!a || !a.enabled)
        return "";
    const p = animationPreset(a.preset);
    if (!p)
        return "";
    const lines = ["-- Window animations (" + (ANIMATIONS[a.preset] ? a.preset : "smooth") + "); skipped where this Hyprland has no such calls.",
        "if type(hl.curve) == \"function\" and type(hl.animation) == \"function\" then",
        "    pcall(function()"];
    for (const c of p.curves)
        lines.push("        hl.curve(\"" + c.name + "\", { type = \"bezier\", points = { {" + c.points[0].join(", ") + "}, {" + c.points[1].join(", ") + "} } })");
    for (const x of p.animations)
        lines.push("        hl.animation({ leaf = \"" + x.leaf + "\", enabled = true, speed = " + x.speed + ", bezier = \"" + x.curve + "\"" + (x.style ? ", style = \"" + x.style + "\"" : "") + " })");
    lines.push("    end)", "end");
    return lines.join("\n") + "\n";
}

// The shell theme for Hyprland's Lua config (written to
// ~/.config/hypr/sxmshell-theme.lua, loaded by sxmshell.lua).
// t: { active: [hex...], inactive: hex, rounding, blur?: {enabled, size, passes, vibrancy, noise} }
function themeLua(t) {
    const active = (t.active || []).map(c => hyprColor(c, 0xee)).filter(c => c !== "");
    const inactive = hyprColor(t.inactive, 0xaa);
    const col = [];
    if (active.length > 0)
        col.push("active_border = { colors = { " + active.map(c => '"' + c + '"').join(", ") + " }, angle = 45 }");
    if (inactive !== "")
        col.push('inactive_border = "' + inactive + '"');
    const deco = ["rounding = " + Math.max(0, Math.round(_num(t.rounding)))];
    const b = t.blur;
    if (b)
        deco.push("blur = { enabled = " + (b.enabled ? "true" : "false") + ", size = " + Math.round(_num(b.size)) + ", passes = " + Math.round(_num(b.passes)) + ", vibrancy = " + _num(b.vibrancy) + ", noise = " + _num(b.noise) + " }");
    const anim = t.animations ? _luaAnimations(t.animations).join("\n") + "\n" : "";
    return "-- Written by SxMshell from its theme; changes here are overwritten.\n" + "hl.config({\n" + "    general = { col = { " + col.join(", ") + " } },\n" + "    decoration = { " + deco.join(", ") + " },\n" + anim + "})\n" + _luaPreset(t.animations);
}

// The same for a classic hyprland.conf, as one `hyprctl --batch` string.
function themeKeywords(t) {
    const active = (t.active || []).map(c => hyprColor(c, 0xee)).filter(c => c !== "");
    const inactive = hyprColor(t.inactive, 0xaa);
    const out = [];
    if (active.length > 0)
        out.push("keyword general:col.active_border " + active.join(" ") + " 45deg");
    if (inactive !== "")
        out.push("keyword general:col.inactive_border " + inactive);
    out.push("keyword decoration:rounding " + Math.max(0, Math.round(_num(t.rounding))));
    const a = t.animations;
    if (a) {
        out.push("keyword animations:enabled " + (a.enabled ? 1 : 0));
        const p = a.enabled ? animationPreset(a.preset) : null;
        if (p) {
            for (const c of p.curves)
                out.push("keyword bezier " + c.name + "," + c.points[0].join(",") + "," + c.points[1].join(","));
            for (const x of p.animations)
                out.push("keyword animation " + x.leaf + ",1," + x.speed + "," + x.curve + (x.style ? "," + x.style : ""));
        }
    }
    return out.join(" ; ");
}
