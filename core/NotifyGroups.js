.pragma library

// Notification history grouped by app for the control center.

// history (newest first) -> [{ key, app, items }], newest group first.
// Notifications without an app name stay on their own.
function group(history) {
    const groups = [];
    const byKey = {};
    for (const n of history) {
        const app = n.appName || "";
        const key = app !== "" ? app : "#" + n.id;
        let g = byKey[key];
        if (!g) {
            g = { key: key, app: app, items: [] };
            byKey[key] = g;
            groups.push(g);
        }
        g.items.push(n);
    }
    return groups;
}

// A collapsed group shows its newest notification only.
function visible(g, expanded) {
    return expanded ? g.items : g.items.slice(0, 1);
}
