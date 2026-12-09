.pragma library

// Screenshot helpers: file names and the window boxes slurp offers.

function pad(n) {
    return (n < 10 ? "0" : "") + n;
}

function fileName(d) {
    return "Screenshot_" + d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) + "_" + pad(d.getHours()) + "-" + pad(d.getMinutes()) + "-" + pad(d.getSeconds()) + ".png";
}

function parse(json) {
    try {
        const v = JSON.parse(json);
        return Array.isArray(v) ? v : [];
    } catch (e) {
        return [];
    }
}

// hyprctl -j clients / monitors -> "x,y wxh title" lines (slurp -r input)
// for the windows that are on screen right now.
function windowBoxes(clientsJson, monitorsJson) {
    const visible = new Set();
    for (const m of parse(monitorsJson)) {
        if (m.activeWorkspace)
            visible.add(m.activeWorkspace.id);
        if (m.specialWorkspace && m.specialWorkspace.id)
            visible.add(m.specialWorkspace.id);
    }
    return parse(clientsJson).filter(c => c.mapped && !c.hidden && c.workspace && visible.has(c.workspace.id) && c.at && c.size).map(c => c.at[0] + "," + c.at[1] + " " + c.size[0] + "x" + c.size[1] + " " + String(c.title || "").replace(/\s+/g, " ").trim()).join("\n");
}

function focusedOutput(monitorsJson) {
    const m = parse(monitorsJson).find(m => m.focused);
    return m ? m.name : "";
}
