.pragma library

// Settings -> Windows and Accessibility, for Hyprland: touchpad gestures,
// window rules and the screen magnifier. A Lua config gets
// ~/.config/hypr/sxmshell-extras.lua (data only, applied by sxmshell.lua);
// a classic config gets hyprctl keywords.

const DIRECTIONS = ["horizontal", "vertical", "left", "right", "up", "down"];
// Shell actions a gesture can open (global shortcuts of the shell).
const SHELL_ACTIONS = ["overview", "launcher", "controlcenter", "notifications", "switcher", "lock"];
const GESTURE_ACTIONS = ["workspace"].concat(SHELL_ACTIONS).concat(["close", "fullscreen", "float"]);

function gestureActions() {
    return GESTURE_ACTIONS;
}
function directions() {
    return DIRECTIONS;
}

function cleanGestures(list) {
    const out = [];
    const seen = {};
    for (const g of list || []) {
        if (!g)
            continue;
        const fingers = Number(g.fingers);
        if (!(fingers >= 3 && fingers <= 5) || DIRECTIONS.indexOf(g.direction) < 0 || GESTURE_ACTIONS.indexOf(g.action) < 0)
            continue;
        // A workspace swipe only goes sideways.
        if (g.action === "workspace" && g.direction !== "horizontal")
            continue;
        const key = fingers + ":" + g.direction;
        if (seen[key])
            continue;
        seen[key] = true;
        out.push({ fingers: fingers, direction: g.direction, action: g.action });
    }
    return out;
}

// An app id as a whole-word regex: "org.gnome.Nautilus" -> "^(org\.gnome\.Nautilus)$".
function exact(appId) {
    return "^(" + String(appId).replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + ")$";
}

// { app, title?, workspace (0 = any), silent, float, pin, opacity (0..1, 1 = as is) }
function cleanRules(list) {
    const out = [];
    for (const r of list || []) {
        if (!r)
            continue;
        const app = String(r.app || "").trim();
        if (!/^[A-Za-z0-9._ -]{1,100}$/.test(app))
            continue;
        const ws = Number(r.workspace) || 0;
        const op = Number(r.opacity);
        const rule = {
            app: app,
            workspace: ws >= 1 && ws <= 99 ? Math.floor(ws) : 0,
            silent: !!r.silent,
            float: !!r.float,
            pin: !!r.pin && !!r.float,
            opacity: op > 0.1 && op < 1 ? Math.round(op * 100) / 100 : 1
        };
        if (rule.workspace === 0 && !rule.float && rule.opacity === 1)
            continue;
        out.push(rule);
    }
    return out;
}

function cleanZoom(z) {
    const v = Number(z);
    return v > 1 ? Math.min(5, Math.round(v * 100) / 100) : 1;
}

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

// d: { gestures, rules, zoom }
function luaData(d) {
    const lines = ["-- Written by SxMshell (Settings -> Windows, Accessibility); changes here are overwritten.", "return {", "    gestures = {"];
    for (const g of cleanGestures(d.gestures))
        lines.push("        { fingers = " + g.fingers + ", direction = " + _lua(g.direction) + ", action = " + _lua(g.action) + " },");
    lines.push("    },", "    rules = {");
    for (const r of cleanRules(d.rules))
        lines.push("        { class = " + _lua(exact(r.app)) + ", workspace = " + r.workspace + ", silent = " + r.silent + ", float = " + r.float + ", pin = " + r.pin + ", opacity = " + r.opacity + " },");
    lines.push("    },", "    zoom = " + cleanZoom(d.zoom) + ",", "}", "");
    return lines.join("\n");
}

function _confGesture(g) {
    const dsp = {
        close: "dispatcher,killactive",
        fullscreen: "fullscreen",
        float: "float"
    };
    const act = g.action === "workspace" ? "workspace" : SHELL_ACTIONS.indexOf(g.action) >= 0 ? "dispatcher,global,sxmshell:" + g.action : dsp[g.action];
    return "keyword gesture " + g.fingers + "," + g.direction + "," + act;
}

// The same as hyprctl --batch for a classic hyprland.conf.
function confBatch(d) {
    const out = [];
    for (const g of cleanGestures(d.gestures))
        out.push(_confGesture(g));
    for (const r of cleanRules(d.rules)) {
        const m = "class:" + exact(r.app);
        if (r.workspace > 0)
            out.push("keyword windowrulev2 workspace " + r.workspace + (r.silent ? " silent" : "") + "," + m);
        if (r.float)
            out.push("keyword windowrulev2 float," + m);
        if (r.pin)
            out.push("keyword windowrulev2 pin," + m);
        if (r.opacity < 1)
            out.push("keyword windowrulev2 opacity " + r.opacity + "," + m);
    }
    out.push("keyword cursor:zoom_factor " + cleanZoom(d.zoom));
    return out.join(" ; ");
}

// App ids of the open windows (hyprctl -j clients), for picking a rule's app.
function openApps(json) {
    let v;
    try {
        v = JSON.parse(json);
    } catch (e) {
        return [];
    }
    const seen = {};
    const out = [];
    for (const c of Array.isArray(v) ? v : []) {
        const id = c && (c.class || c.initialClass);
        if (id && !seen[id]) {
            seen[id] = true;
            out.push(id);
        }
    }
    return out.sort((a, b) => a.toLowerCase().localeCompare(b.toLowerCase()));
}
