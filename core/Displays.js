.pragma library

// Display settings on Hyprland: hyprctl -j monitors all -> rules for
// `hyprctl keyword monitor` and a sourceable config file.

function parse(json) {
    try {
        const v = JSON.parse(json);
        return Array.isArray(v) ? v : [];
    } catch (e) {
        return [];
    }
}

function modeKey(w, h, hz) {
    return w + "x" + h + "@" + Number(hz).toFixed(2);
}

function splitMode(mode) {
    const m = /^(\d+)x(\d+)@([\d.]+)$/.exec(mode || "");
    return m ? { w: Number(m[1]), h: Number(m[2]), hz: Number(m[3]) } : { w: 0, h: 0, hz: 0 };
}

function parseMonitors(json) {
    return parse(json).map(m => {
        const seen = {};
        const modes = [];
        for (const a of m.availableModes || []) {
            const k = a.replace(/Hz$/, "");
            const p = splitMode(k);
            if (!p.w || seen[k])
                continue;
            seen[k] = true;
            modes.push(modeKey(p.w, p.h, p.hz));
        }
        modes.sort((a, b) => {
            const x = splitMode(a), y = splitMode(b);
            return y.w * y.h - x.w * x.h || y.hz - x.hz;
        });
        return {
            name: m.name,
            description: m.description || ((m.make || "") + " " + (m.model || "")).trim(),
            mode: modeKey(m.width, m.height, m.refreshRate),
            modes: modes,
            x: m.x || 0,
            y: m.y || 0,
            position: "",
            scale: m.scale > 0 ? m.scale : 1,
            transform: m.transform || 0,
            disabled: !!m.disabled,
            vrr: !!m.vrr
        };
    });
}

function number(n) {
    return String(Number(Number(n).toFixed(4)));
}

// name,mode,position,scale[,transform,N][,vrr,1]   or   name,disable
function monitorLine(m) {
    if (m.disabled)
        return m.name + ",disable";
    let line = m.name + "," + m.mode + "," + (m.position || (m.x + "x" + m.y)) + "," + number(m.scale);
    if (m.transform)
        line += ",transform," + m.transform;
    if (m.vrr)
        line += ",vrr,1";
    return line;
}

const SCALES = [1, 1.25, 1.5, 1.6, 1.75, 2, 2.5, 3];

// Hyprland wants the logical size in whole pixels.
function scalesFor(mode) {
    const p = splitMode(mode);
    if (!p.w)
        return [1];
    const whole = v => Math.abs(v - Math.round(v)) < 0.01;
    return SCALES.filter(s => whole(p.w / s) && whole(p.h / s));
}

// Monitor names end up in config files and shell commands.
function goodName(n) {
    return /^[A-Za-z0-9_.:-]+$/.test(String(n || ""));
}

function _primaryOf(monitors, primary) {
    return monitors.some(m => m.name === primary && !m.disabled && goodName(m.name)) ? primary : "";
}

function configText(monitors, primary) {
    const ok = monitors.filter(m => goodName(m.name));
    let t = "# Written by SxMshell (Settings -> Displays). Source it from hyprland.conf:\n" + "#   source = ~/.config/hypr/sxmshell-monitors.conf\n\n" + ok.map(m => "monitor = " + monitorLine(m)).join("\n") + "\n";
    const p = _primaryOf(ok, primary);
    if (p !== "")
        t += "\n# Primary screen: workspace 1 opens there, X11 apps treat it as primary.\n" + "workspace = 1, monitor:" + p + ", default:true\n" + "exec-once = xrandr --output " + p + " --primary\n";
    return t;
}

// The same for Hyprland's Lua config: ~/.config/hypr/sxmshell-monitors.lua,
// loaded by sxmshell.lua. Each call on its own, so one Hyprland doesn't
// understand leaves the others working.
function luaText(monitors, primary) {
    const ok = monitors.filter(m => goodName(m.name));
    const lines = ["-- Written by SxMshell (Settings -> Displays); loaded by sxmshell.lua."];
    for (const m of ok) {
        if (m.disabled) {
            lines.push('pcall(hl.monitor, { output = "' + m.name + '", disabled = true })');
            continue;
        }
        const p = splitMode(m.mode);
        if (!p.w)
            continue;
        const pos = m.position === "auto" ? "auto" : (Math.round(m.x) + "x" + Math.round(m.y));
        let f = 'output = "' + m.name + '", mode = "' + modeKey(p.w, p.h, p.hz) + '", position = "' + pos + '", scale = ' + number(m.scale);
        if (m.transform)
            f += ", transform = " + (Number(m.transform) | 0);
        if (m.vrr)
            f += ", vrr = 1";
        lines.push("pcall(hl.monitor, { " + f + " })");
    }
    const pr = _primaryOf(ok, primary);
    if (pr !== "") {
        lines.push("-- Primary screen: workspace 1 opens there, X11 apps treat it as primary.");
        lines.push('pcall(hl.workspace_rule, { workspace = "1", monitor = "' + pr + '", default = true })');
        lines.push('pcall(hl.on, "hyprland.start", function() hl.exec_cmd("xrandr --output ' + pr + ' --primary") end)');
    }
    return lines.join("\n") + "\n";
}

// Logical size: pixels / scale, sides swapped when turned 90° or 270°.
function logicalSize(m) {
    const p = splitMode(m.mode);
    let w = Math.round(p.w / (m.scale || 1)), h = Math.round(p.h / (m.scale || 1));
    if (m.transform % 2 === 1)
        return { w: h, h: w };
    return { w: w, h: h };
}

function _overlaps(a, b) {
    return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
}

// Where a screen dropped at (x, y) (logical pixels, top-left) ends up: against
// the nearest edge of another screen, without overlapping any, its other side
// lined up with that screen's when it is close.
function snap(monitors, name, x, y) {
    const me = monitors.find(m => m.name === name);
    if (!me)
        return { x: x, y: y };
    const size = logicalSize(me);
    const others = monitors.filter(m => m.name !== name && !m.disabled).map(m => Object.assign({ x: m.x, y: m.y }, logicalSize(m)));
    if (!others.length)
        return { x: me.x, y: me.y };
    const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
    // Slide along the edge, lining up with the start or end when close.
    const along = (drop, start, len, mine) => {
        const v = clamp(drop, start - mine + 1, start + len - 1);
        const near = mine / 8;
        for (const a of [start, start + len - mine])
            if (Math.abs(v - a) <= near)
                return a;
        return v;
    };
    let best = null;
    for (const o of others) {
        const cands = [
            { x: o.x - size.w, y: along(y, o.y, o.h, size.h) },
            { x: o.x + o.w, y: along(y, o.y, o.h, size.h) },
            { x: along(x, o.x, o.w, size.w), y: o.y - size.h },
            { x: along(x, o.x, o.w, size.w), y: o.y + o.h }
        ];
        for (const c of cands) {
            const box = { x: c.x, y: c.y, w: size.w, h: size.h };
            if (others.some(b => _overlaps(box, b)))
                continue;
            const d = Math.hypot(c.x - x, c.y - y);
            if (!best || d < best.d)
                best = { x: Math.round(c.x), y: Math.round(c.y), d: d };
        }
    }
    return best ? { x: best.x, y: best.y } : { x: me.x, y: me.y };
}

// Shift every screen so the primary one sits at 0x0 (or, without one, the
// top-left of the whole layout).
function normalize(monitors, primary) {
    const on = monitors.filter(m => !m.disabled);
    if (!on.length)
        return monitors;
    const p = on.find(m => m.name === primary);
    const dx = p ? p.x : Math.min(...on.map(m => m.x));
    const dy = p ? p.y : Math.min(...on.map(m => m.y));
    return monitors.map(m => Object.assign({}, m, { x: m.x - dx, y: m.y - dy }));
}

// Boxes for a picture of the layout, scaled into width x height.
function arrangement(monitors, width, height) {
    const boxes = monitors.filter(m => !m.disabled).map(m => {
        const p = splitMode(m.mode);
        let w = p.w / m.scale, h = p.h / m.scale;
        if (m.transform % 2 === 1) {
            const t = w;
            w = h;
            h = t;
        }
        return { name: m.name, x: m.x, y: m.y, w: w, h: h };
    });
    if (!boxes.length)
        return [];
    const minX = Math.min(...boxes.map(b => b.x)), minY = Math.min(...boxes.map(b => b.y));
    const maxX = Math.max(...boxes.map(b => b.x + b.w)), maxY = Math.max(...boxes.map(b => b.y + b.h));
    const k = Math.min(width / (maxX - minX), height / (maxY - minY));
    return boxes.map(b => ({ name: b.name, x: (b.x - minX) * k, y: (b.y - minY) * k, w: b.w * k, h: b.h * k }));
}

// Hyprland names a screen "Unknown-1" when it is driven by the firmware's
// framebuffer (simpledrm): the graphics card's driver did not load, only one
// low mode is offered and other screens are missing. Nothing is applied then,
// so the saved settings of the real screens (DP-1…) stay.
function noDriver(monitors) {
    return (monitors || []).some(m => /^Unknown-\d+$/.test(String(m.name || "")));
}
