.pragma library

// Wallpaper picker helpers.

// The next (delta 1) or previous (-1) picture; the first one if the
// current wallpaper is not in the list.
function step(list, current, delta) {
    if (!list.length)
        return "";
    const i = list.indexOf(current);
    if (i < 0)
        return list[0];
    return list[(i + delta + list.length) % list.length];
}

// A picture other than the current one; r is a number in [0, 1).
function randomOther(list, current, r) {
    const others = list.filter(p => p !== current);
    if (!others.length)
        return list.length ? list[0] : "";
    return others[Math.min(others.length - 1, Math.floor(r * others.length))];
}

function clamp01(v) {
    return Math.max(0, Math.min(1, v));
}

// swww --transition-pos takes fractions with the origin at the bottom left.
function transitionPos(x, y, width, height) {
    if (!(width > 0) || !(height > 0))
        return "0.500,0.500";
    return clamp01(x / width).toFixed(3) + "," + clamp01(1 - y / height).toFixed(3);
}

// A picture per workspace (wallpaper.workspaces: { "3": path }).
// screens: [{ name, workspace }]; fallback: the shared wallpaper; shown:
// { output: path } already on screen. Returns [{ output, path }] for the
// screens that need a new picture.
function workspaceChanges(screens, map, fallback, shown) {
    map = map || {};
    shown = shown || {};
    const out = [];
    for (const s of screens) {
        const path = map[String(s.workspace)] || fallback || "";
        if (path !== "" && shown[s.name] !== path)
            out.push({ output: s.name, path: path });
    }
    return out;
}

function groupByPath(changes) {
    const groups = [];
    for (const c of changes) {
        let g = groups.find(x => x.path === c.path);
        if (!g)
            groups.push(g = { path: c.path, outputs: [] });
        g.outputs.push(c.output);
    }
    return groups;
}

// What to show at login when swww/hyprpaper report nothing: the last
// picture that was set, else the shell's own. Nothing while a live
// wallpaper is set to come back (LiveWallpaper starts it).
function startupPick(detected, saved, liveActive, fallback) {
    if (detected || liveActive)
        return "";
    return saved || fallback;
}

// A picture path the shell may hand to tools (swww, hyprpaper, matugen,
// ImageMagick): a full path. "file://" and a leading "~/" are turned into
// one; anything else (relative, "-x", more than one line) -> "".
function safePath(path, home) {
    let p = String(path ?? "").trim();
    if (p.startsWith("file://")) {
        try {
            p = decodeURIComponent(p.slice(7));
        } catch (e) {
            return "";
        }
    }
    const h = String(home ?? "").replace(/\/+$/, "");
    if (p.startsWith("~/") && h.startsWith("/"))
        p = h + p.slice(1);
    if (!p.startsWith("/") || /[\n\r\0]/.test(p))
        return "";
    return p;
}
