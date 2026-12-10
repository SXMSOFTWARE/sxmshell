import QtQuick
import Quickshell
import qs.config
import Quickshell.Io
import qs.core
import qs.services

// No swww and no hyprpaper: the wallpaper stays, the picker says why.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1100
    property int finishAt: 1200

    property Timer pick: Timer {
        interval: 700
        running: true
        onTriggered: StubDesktop.windowByNamespace("sxmshell-wallpaper").setAt(1)
    }
    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            if (Wallpaper.error.indexOf("no wallpaper daemon") !== 0)
                console.warn("error:", Wallpaper.error);
            if (Wallpaper.current !== "/home/sxm/Pictures/dunes.jpg")
                console.warn("current changed:", Wallpaper.current);
            if (Wallpaper.busy)
                console.warn("still busy");
        }
    }

    function run() {
        // These cover the swww/awww backend; the shell-drawn one has its own state.
        Config.wallpaper.backend = "swww";
        StubProcesses.outputs = [{ match: "/wallpaper.sh", code: 3, err: "no wallpaper daemon: install swww (or run hyprpaper)\n", out: "" }].concat(StubProcesses.outputs);
        ShellState.toggleWallpaper();
    }
}
