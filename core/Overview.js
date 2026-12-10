.pragma library

// Workspace overview: hyprctl -j clients / monitors -> workspaces with
// their windows as fractions of the monitor each window is on.

function parse(json) {
    try {
        const v = JSON.parse(json);
        return Array.isArray(v) ? v : [];
    } catch (e) {
        return [];
    }
}

// Logical size: hyprctl reports pixels; rotated outputs swap the sides.
function logical(m) {
    const scale = m.scale > 0 ? m.scale : 1;
    let w = (m.width || 1920) / scale;
    let h = (m.height || 1080) / scale;
    if (m.transform % 2 === 1) {
        const t = w;
        w = h;
        h = t;
    }
    return { x: m.x || 0, y: m.y || 0, w: w, h: h };
}

function clamp01(v) {
    return Math.max(0, Math.min(1, v));
}

// Workspaces 1..max(count, highest occupied); special workspaces left out.
function build(clientsJson, monitorsJson, count) {
    const monitors = parse(monitorsJson);
    const byId = {};
    for (const m of monitors)
        byId[m.id] = logical(m);
    const focused = monitors.find(m => m.focused) || monitors[0];
    const geo = focused ? logical(focused) : { x: 0, y: 0, w: 1920, h: 1080 };

    const windows = parse(clientsJson).filter(c => c.mapped && !c.hidden && c.workspace && c.workspace.id > 0 && c.at && c.size);
    let last = Math.max(1, count || 0);
    for (const c of windows)
        last = Math.max(last, c.workspace.id);

    const workspaces = [];
    for (let id = 1; id <= last; id++)
        workspaces.push({ id: id, windows: [] });

    // Most recently focused last, so it is drawn on top.
    windows.sort((a, b) => (b.focusHistoryID ?? 0) - (a.focusHistoryID ?? 0));
    for (const c of windows) {
        const m = byId[c.monitor] || geo;
        workspaces[c.workspace.id - 1].windows.push({
            address: c.address,
            title: c.title || "",
            cls: c.class || c.initialClass || "",
            x: clamp01((c.at[0] - m.x) / m.w),
            y: clamp01((c.at[1] - m.y) / m.h),
            w: clamp01(c.size[0] / m.w),
            h: clamp01(c.size[1] / m.h)
        });
    }

    return {
        workspaces: workspaces,
        active: focused && focused.activeWorkspace ? focused.activeWorkspace.id : 1,
        aspect: geo.w / geo.h
    };
}

// Keyboard movement over workspaces 1..count laid out in `columns`.
function step(id, dir, count, columns) {
    const i = id - 1;
    const col = i % columns;
    const row = Math.floor(i / columns);
    const lastRow = Math.floor((count - 1) / columns);
    if (dir === "left")
        return col > 0 ? id - 1 : id;
    if (dir === "right")
        return col < columns - 1 && id < count ? id + 1 : id;
    if (dir === "up")
        return row > 0 ? id - columns : id;
    if (dir === "down") {
        if (id + columns <= count)
            return id + columns;
        return row < lastRow ? count : id;
    }
    return id;
}

// SUPER+N: the lowest workspace number not in use, or -1 when all of
// 1..limit are taken.
// limit 0: no limit.
function firstEmpty(usedIds, limit) {
    const used = new Set((usedIds || []).filter(id => id > 0));
    const last = limit > 0 ? limit : used.size + 1;
    for (let id = 1; id <= last; id++)
        if (!used.has(id))
            return id;
    return -1;
}

// A window dropped on another workspace, before hyprctl confirms it: a new
// model (the old one stays as it was), grown when the target is past the end.
function moveLocal(data, address, target) {
    let from = null;
    for (const ws of data.workspaces)
        if (ws.windows.some(w => w.address === address))
            from = ws;
    if (!from || from.id === target)
        return data;
    const win = from.windows.find(w => w.address === address);
    const list = data.workspaces.map(ws => ({ id: ws.id, windows: ws.windows.filter(w => w.address !== address) }));
    for (let id = list.length + 1; id <= target; id++)
        list.push({ id: id, windows: [] });
    list[target - 1].windows.push(win);
    return { workspaces: list, active: data.active, aspect: data.aspect };
}

// At least `count` tiles: empty ones added after the last.
function withCount(data, count) {
    const list = data.workspaces.slice();
    for (let id = list.length + 1; id <= count; id++)
        list.push({ id: id, windows: [] });
    return { workspaces: list, active: data.active, aspect: data.aspect };
}
