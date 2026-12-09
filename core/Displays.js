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

function configText(monitors) {
    return "# Written by SxMshell (Settings -> Displays). Source it from hyprland.conf:\n" + "#   source = ~/.config/hypr/sxmshell-monitors.conf\n\n" + monitors.map(m => "monitor = " + monitorLine(m)).join("\n") + "\n";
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
