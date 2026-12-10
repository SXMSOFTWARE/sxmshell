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
    m = /^workspace (e[+-]\d+)$/.exec(s);
    if (m)
        return 'hl.dsp.focus({ workspace = "' + m[1] + '" })';
    m = /^focuswindow (address:0x[0-9a-fA-F]+)$/.exec(s);
    if (m)
        return 'hl.dsp.focus({ window = "' + m[1] + '" })';
    if (s === "exit")
        return "hl.dsp.exit()";
    return "";
}

function dispatchText(cmd, lua) {
    return lua ? luaDispatch(cmd) : String(cmd);
}

// Output of the probe in Compositor.qml: "lua" when hyprland.lua exists.
function isLuaProbe(out) {
    return String(out || "").trim() === "lua";
}
