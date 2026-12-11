.pragma library

// Hyprland key bindings: what each key does, and the files that carry the
// changes made in Settings -> Shortcuts.
//
// Keys are written the way Hyprland's Lua config takes them: modifiers in a
// fixed order, then the key, joined by " + " ("SUPER + SHIFT + S").
// sxmshell.lua holds the same defaults and builds the actual dispatchers;
// the shell only ever hands it data (action ids, keys, an argument).

// id, default keys, label, and how a classic hyprland.conf binds it.
const ACTIONS = [
    { id: "launcher", keys: "SUPER + SPACE", label: "Launcher", conf: "global,sxmshell:launcher" },
    { id: "controlcenter", keys: "SUPER + A", label: "Control center", conf: "global,sxmshell:controlcenter" },
    { id: "processes", keys: "CTRL + SHIFT + ESCAPE", label: "Processes", conf: "global,sxmshell:processes" },
    { id: "settings", keys: "SUPER + COMMA", label: "Settings", conf: "global,sxmshell:settings" },
    { id: "lock", keys: "SUPER + L", label: "Lock", conf: "global,sxmshell:lock" },
    { id: "power", keys: "SUPER + ESCAPE", label: "Power menu", conf: "global,sxmshell:power" },
    { id: "clipboard", keys: "SUPER + V", label: "Clipboard history", conf: "global,sxmshell:clipboard" },
    { id: "screenshot", keys: "SUPER + SHIFT + S", label: "Screenshot", conf: "global,sxmshell:screenshot" },
    { id: "screenshot-print", keys: "Print", label: "Screenshot (Print key)", conf: "global,sxmshell:screenshot" },
    { id: "screenshot-screen", keys: "SHIFT + Print", label: "Screenshot of the screen", conf: "global,sxmshell:screenshot-screen" },
    { id: "record", keys: "SUPER + SHIFT + R", label: "Record the screen (again to stop)", conf: "global,sxmshell:record" },
    { id: "colorpicker", keys: "SUPER + SHIFT + C", label: "Pick a colour", conf: "global,sxmshell:colorpicker" },
    { id: "ocr", keys: "SUPER + SHIFT + T", label: "Copy text from the screen", conf: "global,sxmshell:ocr" },
    { id: "caffeine", keys: "SUPER + SHIFT + A", label: "Stay awake", conf: "global,sxmshell:caffeine" },
    { id: "gamemode", keys: "SUPER + SHIFT + G", label: "Game mode", conf: "global,sxmshell:gamemode" },
    { id: "keyboard-next", keys: "SUPER + ALT + SPACE", label: "Next keyboard layout", conf: "global,sxmshell:keyboard-next" },
    { id: "wallpaper", keys: "SUPER + W", label: "Wallpaper", conf: "global,sxmshell:wallpaper" },
    { id: "overview", keys: "SUPER + TAB", label: "Workspace overview", conf: "global,sxmshell:overview" },
    { id: "overview-2", keys: "SUPER + O", label: "Workspace overview (second key)", conf: "global,sxmshell:overview" },
    { id: "shortcuts", keys: "SUPER + SLASH", label: "Shortcut guide", conf: "global,sxmshell:shortcuts" },
    { id: "shortcuts-2", keys: "SUPER + F1", label: "Shortcut guide (second key)", conf: "global,sxmshell:shortcuts" },
    { id: "switcher", keys: "ALT + TAB", label: "Switch windows", conf: "global,sxmshell:switcher" },
    { id: "switcher-back", keys: "ALT + SHIFT + TAB", label: "Switch windows (backwards)", conf: "global,sxmshell:switcher-back" },
    { id: "zoom-in", keys: "SUPER + EQUAL", label: "Magnifier: zoom in", conf: "global,sxmshell:zoom-in" },
    { id: "zoom-out", keys: "SUPER + MINUS", label: "Magnifier: zoom out", conf: "global,sxmshell:zoom-out" },
    { id: "workspace-new", keys: "SUPER + N", label: "New workspace", conf: "global,sxmshell:workspace-new" },
    { id: "dnd", keys: "SUPER + SHIFT + N", label: "Do not disturb", conf: "global,sxmshell:dnd" },
    { id: "focus", keys: "SUPER + SHIFT + F", label: "Focus session", conf: "global,sxmshell:focus" },
    { id: "cellar", keys: "SUPER + SHIFT + W", label: "SxMcellar (Wine)", conf: "global,sxmshell:cellar" },
    { id: "close", keys: "SUPER + Q", label: "Close the window", conf: "killactive," },
    { id: "terminal", keys: "SUPER + RETURN", label: "Terminal", conf: "exec,kitty" },
    { id: "fullscreen", keys: "SUPER + F", label: "Fit to the screen", conf: "fullscreen, 1" },
    { id: "fullscreen-full", keys: "SUPER + CTRL + F", label: "Fullscreen", conf: "fullscreen, 0" },
    { id: "float", keys: "SUPER + T", label: "Floating window", conf: "togglefloating," },
    { id: "monitor-next", keys: "SUPER + M", label: "Move the window to the other monitor", conf: "movewindow,mon:+1" }
];

// Actions a key added in Settings can run; `arg` says what it takes.
const EXTRA = [
    { id: "exec", label: "Run a command", arg: "command" },
    { id: "workspace", label: "Go to workspace", arg: "number" },
    { id: "move-to-workspace", label: "Move the window to workspace", arg: "number" }
];

const MODS = ["SUPER", "CTRL", "ALT", "SHIFT"];
const MOD_ALIASES = { super: "SUPER", win: "SUPER", meta: "SUPER", mod4: "SUPER", ctrl: "CTRL", control: "CTRL", alt: "ALT", mod1: "ALT", shift: "SHIFT" };
const KEY = /^(?:[A-Za-z0-9]|F[0-9]{1,2}|[A-Za-z][A-Za-z0-9_]{1,30})$/;

function actionIds() {
    return ACTIONS.map(a => a.id);
}

// "super+shift+s" -> "SUPER + SHIFT + S"; "" when it is not a combination.
function normalize(text) {
    const parts = String(text || "").split("+").map(p => p.trim()).filter(p => p !== "");
    if (parts.length === 0)
        return "";
    const mods = [];
    let key = "";
    for (let i = 0; i < parts.length; i++) {
        const m = MOD_ALIASES[parts[i].toLowerCase()];
        if (m && i < parts.length - 1) {
            if (mods.indexOf(m) < 0)
                mods.push(m);
        } else if (i === parts.length - 1 && !m) {
            key = parts[i];
        } else {
            return "";
        }
    }
    if (!KEY.test(key))
        return "";
    if (key.length === 1)
        key = key.toUpperCase();
    else if (!/^F[0-9]+$/.test(key) && key !== "Print")
        key = key.toUpperCase();
    mods.sort((a, b) => MODS.indexOf(a) - MODS.indexOf(b));
    return mods.concat([key]).join(" + ");
}

// Qt key codes the recorder sees -> Hyprland key names.
const QT_KEYS = {
    0x01000000: "ESCAPE", 0x01000001: "TAB", 0x01000003: "BACKSPACE", 0x01000004: "RETURN",
    0x01000005: "RETURN", 0x01000006: "INSERT", 0x01000007: "DELETE", 0x01000009: "Print",
    0x01000010: "HOME", 0x01000011: "END", 0x01000012: "LEFT", 0x01000013: "UP",
    0x01000014: "RIGHT", 0x01000015: "DOWN", 0x01000016: "PAGE_UP", 0x01000017: "PAGE_DOWN",
    0x20: "SPACE", 0x2c: "COMMA", 0x2e: "PERIOD", 0x2d: "MINUS", 0x3d: "EQUAL", 0x2f: "SLASH"
};

function fromEvent(key, modifiers) {
    let name = QT_KEYS[key] || "";
    if (!name && ((key >= 0x30 && key <= 0x39) || (key >= 0x41 && key <= 0x5a)))
        name = String.fromCharCode(key);
    if (!name && key >= 0x01000030 && key <= 0x0100003b)
        name = "F" + (key - 0x01000030 + 1);
    if (!name)
        return "";
    const mods = [];
    if (modifiers & 0x10000000)
        mods.push("SUPER");
    if (modifiers & 0x04000000)
        mods.push("CTRL");
    if (modifiers & 0x08000000)
        mods.push("ALT");
    if (modifiers & 0x02000000)
        mods.push("SHIFT");
    return mods.concat([name]).join(" + ");
}

function _cleanExtra(extra) {
    const out = [];
    for (const e of extra || []) {
        const keys = normalize(e && e.keys);
        const a = EXTRA.find(x => x.id === (e && e.action));
        if (!keys || !a)
            continue;
        let arg = String(e.arg === undefined ? "" : e.arg);
        if (a.arg === "number" && !/^[0-9]{1,2}$/.test(arg))
            continue;
        if (a.arg === "command" && (arg.trim() === "" || arg.length > 500))
            continue;
        out.push({ keys: keys, action: a.id, arg: arg });
    }
    return out;
}

// Every binding as Settings shows it: the defaults with their keys changed
// ("" = off), then the added ones.
function effective(overrides, extra) {
    const o = overrides || {};
    const list = ACTIONS.map(a => {
        const has = Object.prototype.hasOwnProperty.call(o, a.id);
        const keys = has ? (o[a.id] === "" ? "" : normalize(o[a.id]) || a.keys) : a.keys;
        return { id: a.id, label: a.label, keys: keys, defaultKeys: a.keys, custom: false };
    });
    _cleanExtra(extra).forEach((e, i) => {
        const a = EXTRA.find(x => x.id === e.action);
        list.push({ id: "extra-" + i, label: a.label, keys: e.keys, action: e.action, arg: e.arg, custom: true, index: i });
    });
    return list;
}

// Keys given to more than one action.
function conflicts(list) {
    const seen = {}, out = [];
    for (const b of list) {
        if (!b.keys)
            continue;
        if (seen[b.keys] && out.indexOf(b.keys) < 0)
            out.push(b.keys);
        seen[b.keys] = true;
    }
    return out;
}

// A Lua string literal: printable text kept, the rest as decimal escapes.
function _lua(s) {
    let out = '"';
    for (const ch of String(s)) {
        const c = ch.codePointAt(0);
        if (ch === '"' || ch === "\\")
            out += "\\" + ch;
        else if (c < 32 || c === 127)
            out += "\\" + String(c).padStart(3, "0");
        else
            out += ch;
    }
    return out + '"';
}

// ~/.config/hypr/sxmshell-binds.lua: data only, read by sxmshell.lua.
function luaData(overrides, extra, altgrRightCtrl) {
    const o = overrides || {};
    const lines = ["-- Written by SxMshell (Settings -> Shortcuts); changes here are overwritten.", "return {", "    keys = {"];
    for (const a of ACTIONS) {
        if (!Object.prototype.hasOwnProperty.call(o, a.id))
            continue;
        const k = o[a.id] === "" ? "" : normalize(o[a.id]);
        if (o[a.id] !== "" && !k)
            continue;
        lines.push("        [" + _lua(a.id) + "] = " + _lua(k) + ",");
    }
    lines.push("    },", "    extra = {");
    for (const e of _cleanExtra(extra))
        lines.push("        { keys = " + _lua(e.keys) + ", action = " + _lua(e.action) + ", arg = " + _lua(e.arg) + " },");
    lines.push("    },", "    altgr_right_ctrl = " + (altgrRightCtrl ? "true" : "false") + ",", "}", "");
    return lines.join("\n");
}

// "SUPER + SHIFT + S" -> "SUPER SHIFT,S" for hyprctl keyword bind.
function _confKeys(keys) {
    const p = keys.split(" + ");
    return p.slice(0, -1).join(" ") + "," + p[p.length - 1];
}

// The same for a classic hyprland.conf: one `hyprctl --batch` string.
function confBatch(overrides, extra, altgrRightCtrl) {
    const o = overrides || {};
    const out = [];
    for (const a of ACTIONS) {
        if (!Object.prototype.hasOwnProperty.call(o, a.id) && a.id !== "monitor-next")
            continue;
        const keys = Object.prototype.hasOwnProperty.call(o, a.id) ? (o[a.id] === "" ? "" : normalize(o[a.id])) : a.keys;
        out.push("keyword unbind " + _confKeys(a.keys));
        if (keys)
            out.push("keyword unbind " + _confKeys(keys), "keyword bind " + _confKeys(keys) + "," + a.conf);
    }
    for (const e of _cleanExtra(extra)) {
        if (e.arg.indexOf(";") >= 0)
            continue;
        const d = e.action === "exec" ? "exec," + e.arg : e.action === "workspace" ? "workspace," + e.arg : "movetoworkspacesilent," + e.arg;
        out.push("keyword unbind " + _confKeys(e.keys), "keyword bind " + _confKeys(e.keys) + "," + d);
    }
    if (altgrRightCtrl)
        out.push("keyword input:kb_options lv3:switch");
    return out.join(" ; ");
}

// The actions a key added in Settings can run (top-level consts are not
// visible through a QML import, functions are).
function extras() {
    return EXTRA;
}

// --- the shortcut guide (Super+/) ------------------------------------------

const GROUPS = [
    { id: "shell", title: "Shell", ids: ["launcher", "controlcenter", "settings", "power", "clipboard", "wallpaper", "processes", "shortcuts", "shortcuts-2"] },
    { id: "windows", title: "Windows and workspaces", ids: ["switcher", "switcher-back", "overview", "overview-2", "close", "terminal", "fullscreen", "fullscreen-full", "float", "monitor-next", "workspace-new"] },
    { id: "screen", title: "Screen", ids: ["screenshot", "screenshot-print", "screenshot-screen", "record", "colorpicker", "ocr", "zoom-in", "zoom-out"] },
    { id: "system", title: "System", ids: ["lock", "caffeine", "gamemode", "keyboard-next", "dnd", "focus"] }
];

// Fixed keys that are not in Settings -> Shortcuts.
const FIXED = {
    windows: [
        { label: "Go to workspace 1 to 10", keys: "SUPER + 1…0" },
        { label: "Move the window to workspace 1 to 10", keys: "SUPER + SHIFT + 1…0" },
        { label: "Next or previous workspace", keys: "SUPER + CTRL + ←/→" }
    ],
    launcher: [
        { label: "Run a shell command", keys: ">" },
        { label: "Calculator and units (10 km mi)", keys: "=" },
        { label: "Emoji (Enter copies)", keys: ":" },
        { label: "Files in your home", keys: "/" },
        { label: "Web search", keys: "?" },
        { label: "Open windows", keys: "@" },
        { label: "Settings pages", keys: "#" },
        { label: "Favorite", keys: "CTRL + F" }
    ]
};

const CAP = { SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift", SPACE: "Space", RETURN: "Enter", ESCAPE: "Esc",
    COMMA: ",", SLASH: "/", EQUAL: "=", MINUS: "-", TAB: "Tab", PERIOD: ".", BACKSPACE: "Backspace" };

// "SUPER + SHIFT + S" -> ["Super", "Shift", "S"], as keycaps.
function caps(keys) {
    if (!keys)
        return [];
    return String(keys).split(" + ").map(k => CAP[k] || (k.length === 1 ? k.toUpperCase() : k));
}

// Sections for the guide: [{ id, title, items: [{ label, caps }] }], the
// bindings filtered by `query` (label or keys), empty sections left out.
// `tr` translates labels and titles.
function guide(list, query, tr) {
    const t = typeof tr === "function" ? tr : (s => s);
    const q = String(query || "").trim().toLowerCase();
    const byId = {};
    for (const b of list || [])
        byId[b.id] = b;
    const match = (label, keys) => q === "" || label.toLowerCase().indexOf(q) >= 0 || String(keys).toLowerCase().indexOf(q) >= 0;
    const item = (label, keys) => ({ label: label, caps: caps(keys) });
    const out = [];
    for (const g of GROUPS) {
        const items = [];
        for (const id of g.ids) {
            const b = byId[id];
            if (b && b.keys !== "" && match(t(b.label), b.keys))
                items.push(item(t(b.label), b.keys));
        }
        for (const f of FIXED[g.id] || [])
            if (match(t(f.label), f.keys))
                items.push(item(t(f.label), f.keys));
        if (items.length)
            out.push({ id: g.id, title: t(g.title), items: items });
    }
    const own = (list || []).filter(b => b.custom && b.keys !== "").map(b => item(t(b.label) + (b.arg ? ": " + b.arg : ""), b.keys)).filter(i => match(i.label, i.caps.join(" ")));
    if (own.length)
        out.push({ id: "own", title: t("Your keys"), items: own });
    const launcher = FIXED.launcher.filter(f => match(t(f.label), f.keys)).map(f => item(t(f.label), f.keys));
    if (launcher.length)
        out.push({ id: "launcher", title: t("In the launcher"), items: launcher });
    return out;
}
