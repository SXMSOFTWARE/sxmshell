pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.themes
import "../core/Utils.js" as Utils

// Installed applications (freedesktop .desktop entries) and search.
Singleton {
    id: root

    readonly property var all: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))

    // id (lower-case, without .desktop) -> entry
    readonly property var byId: {
        const map = {};
        for (const a of all)
            map[a.id.toLowerCase().replace(/\.desktop$/, "")] = a;
        return map;
    }

    readonly property var categories: [
        { id: "all", name: "All", icon: "apps" },
        { id: "favorites", name: "Favorites", icon: "star" },
        { id: "Development", name: "Development", icon: "code" },
        { id: "Network", name: "Internet", icon: "language" },
        { id: "AudioVideo", name: "Media", icon: "play_circle" },
        { id: "Graphics", name: "Graphics", icon: "palette" },
        { id: "Office", name: "Office", icon: "description" },
        { id: "Game", name: "Games", icon: "sports_esports" },
        { id: "System", name: "System", icon: "settings" },
        { id: "Utility", name: "Utilities", icon: "build" }
    ]

    // Resolve a desktop id or Wayland app id to an entry.
    function find(id) {
        if (!id)
            return null;
        const key = id.toLowerCase().replace(/\.desktop$/, "");
        if (byId[key])
            return byId[key];
        // "org.gnome.Nautilus" vs "nautilus", "Code" vs "code"
        const tail = key.split(".").pop();
        for (const k in byId) {
            if (k.split(".").pop() === tail)
                return byId[k];
        }
        return all.find(a => (a.startupClass || "").toLowerCase() === key || a.name.toLowerCase() === key) ?? null;
    }

    function isFavorite(entry) {
        return entry && Config.launcher.favorites.indexOf(entry.id) >= 0;
    }

    function toggleFavorite(entry) {
        const favs = Config.launcher.favorites.slice();
        const i = favs.indexOf(entry.id);
        if (i >= 0)
            favs.splice(i, 1);
        else
            favs.push(entry.id);
        Config.launcher.favorites = favs;
    }

    function search(query, category) {
        let pool = all;
        if (category === "favorites")
            pool = pool.filter(a => isFavorite(a));
        else if (category && category !== "all")
            pool = pool.filter(a => (a.categories || []).indexOf(category) >= 0);

        const q = (query || "").trim();
        if (q === "") {
            const counts = AppState.launchCounts;
            return pool.slice().sort((a, b) => (counts[b.id] || 0) - (counts[a.id] || 0) || a.name.localeCompare(b.name)).slice(0, Config.launcher.maxResults);
        }

        const scored = [];
        for (const a of pool) {
            const s = Math.max(Utils.fuzzyScore(q, a.name) * 1.0, Utils.fuzzyScore(q, a.genericName) * 0.6, Utils.fuzzyScore(q, (a.keywords || []).join(" ")) * 0.5, Utils.fuzzyScore(q, a.comment) * 0.3, Utils.fuzzyScore(q, a.id) * 0.4);
            if (s > 0)
                scored.push({ app: a, score: s + Math.min(50, (AppState.launchCounts[a.id] || 0) * 5) });
        }
        scored.sort((x, y) => y.score - x.score);
        return scored.slice(0, Config.launcher.maxResults).map(x => x.app);
    }

    function recents() {
        return AppState.recentApps.map(id => find(id)).filter(a => a !== null).slice(0, 6);
    }

    // True for a moment after launch() (the cat drips while apps start).
    property bool launching: false

    Timer {
        id: launchingTimer
        interval: Theme.hold(1200)
        onTriggered: root.launching = false
    }

    function launch(entry) {
        if (!entry)
            return;
        AppState.recordLaunch(entry.id);
        root.launching = true;
        launchingTimer.restart();
        if (entry.runInTerminal)
            Quickshell.execDetached([Config.launcher.terminal, "-e", ...entry.command]);
        else
            entry.execute();
    }

    function runCommand(cmd) {
        if (cmd.trim() !== "")
            Quickshell.execDetached(["sh", "-c", cmd]);
    }

    // An image URL for the entry's icon, or "" when the icon theme has none
    // (callers then draw their own fallback; Qt's fallback is a magenta
    // "missing" square). Flatpak and AppImage entries often name a file.
    function iconFor(entry) {
        const icon = entry?.icon || "";
        if (icon.startsWith("/"))
            return "file://" + icon;
        if (icon.includes("://"))
            return icon;
        return icon ? Quickshell.iconPath(icon, true) : "";
    }
}
