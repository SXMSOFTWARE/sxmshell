.pragma library

// Alt+Tab: the windows from `hyprctl -j clients`, the one used last first.

function parse(json) {
    try {
        const v = JSON.parse(json);
        return Array.isArray(v) ? v : [];
    } catch (e) {
        return [];
    }
}

// opts: { scope: "all" | "workspace" | "monitor", workspace: id, monitor: id }
function build(json, opts) {
    const o = opts || {};
    const scope = o.scope || "all";
    return parse(json).filter(c => {
        if (!c || !c.mapped || c.hidden || !c.address)
            return false;
        const ws = c.workspace ? c.workspace.id : 0;
        // Special (scratchpad) workspaces have negative ids.
        if (!(ws > 0))
            return false;
        if (scope === "workspace" && o.workspace !== undefined && ws !== o.workspace)
            return false;
        if (scope === "monitor" && o.monitor !== undefined && c.monitor !== o.monitor)
            return false;
        return true;
    }).sort((a, b) => (a.focusHistoryID ?? 999) - (b.focusHistoryID ?? 999)).map(c => ({
        address: c.address,
        title: c.title || c.initialTitle || "",
        cls: c.class || c.initialClass || "",
        workspace: c.workspace.id,
        monitor: c.monitor,
        floating: !!c.floating,
        fullscreen: !!c.fullscreen,
        width: c.size ? c.size[0] : 0,
        height: c.size ? c.size[1] : 0
    }));
}

// The window Alt+Tab lands on first: the previous one (index 1), or the
// only one there is.
function first(count) {
    return count > 1 ? 1 : 0;
}

// Next (dir 1) or previous (dir -1), wrapping round.
function step(index, count, dir) {
    if (count <= 0)
        return 0;
    return ((index + dir) % count + count) % count;
}

// Hyprland toplevel addresses come without "0x" from Quickshell.
function sameAddress(a, b) {
    const n = s => String(s || "").toLowerCase().replace(/^0x/, "");
    return n(a) !== "" && n(a) === n(b);
}
