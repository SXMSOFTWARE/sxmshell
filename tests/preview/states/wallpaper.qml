import QtQuick
import Quickshell
import qs.core

// Super+W: the wallpaper folder as a grid of 16:9 thumbnails.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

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
            if (!w.grid.activeFocus)
                console.warn("grid has no keyboard focus");
        }
    }

    function run() {
        ShellState.toggleWallpaper();
    }
}
