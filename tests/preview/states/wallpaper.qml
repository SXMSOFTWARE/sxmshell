import QtQuick
import Quickshell
import qs.core
import qs.services

// Super+W: the wallpaper folder as a grid of 16:9 thumbnails.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = root.find(c, name);
            if (f)
                return f;
        }
        return null;
    }

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-wallpaper");
            if (!w || !w.open)
                return console.warn("wallpaper picker not open");
            if (w.grid.count !== 7)
                console.warn("pictures:", w.grid.count);
            const f = w.grid.folders;
            if (f.length !== 2 || f[0] !== Paths.home + "/Pictures/Wallpapers" || f[1] !== Paths.pictures)
                console.warn("picture folders:", JSON.stringify(f));
            const def = root.find(w.contentItem, "defaultWallpaper");
            if (!def || !def.visible)
                console.warn("no Default button");
            else
                def.clicked();
            if (Wallpaper.current !== Wallpaper.defaultPath && !StubDesktop.started.some(c => c.indexOf("wallpaper.sh " + Wallpaper.defaultPath) >= 0))
                console.warn("default not set:", Wallpaper.current, JSON.stringify(StubDesktop.started.filter(c => c.indexOf("wallpaper.sh") >= 0)));
            if (!w.grid.activeFocus)
                console.warn("grid has no keyboard focus");
        }
    }

    function run() {
        ShellState.toggleWallpaper();
    }
}
