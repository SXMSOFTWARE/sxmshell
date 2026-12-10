import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Picking a thumbnail: swww grows the new wallpaper out of that spot, and
// with "colors from it" on, matugen reads the same picture.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1200
    property int finishAt: 1300
    property string fern: ""

    property Timer pick: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-wallpaper");
            root.fern = w.grid.model[2];
            w.setAt(2);
        }
    }
    property Timer check: Timer {
        interval: 1100
        running: true
        onTriggered: {
            root.checked = true;
            const run = StubDesktop.started.filter(c => c.indexOf("/scripts/wallpaper.sh") >= 0);
            if (run.length !== 1 || run[0].indexOf(root.fern + " grow ") < 0)
                return console.warn("wallpaper.sh runs:", JSON.stringify(run));
            if (/ 0\.500,0\.500$/.test(run[0]))
                console.warn("transition starts at the centre, not the thumbnail:", run[0]);
            if (Wallpaper.current !== root.fern || Config.theme.wallpaper !== root.fern)
                console.warn("current / theme wallpaper:", Wallpaper.current, Config.theme.wallpaper);
            if (!StubDesktop.started.some(c => c.indexOf("matugen image " + root.fern) >= 0))
                console.warn("colors were not taken from the new wallpaper");
            if (Wallpaper.busy || Wallpaper.error !== "")
                console.warn("busy / error:", Wallpaper.busy, Wallpaper.error);
        }
    }

    function run() {
        // These cover the swww/awww backend; the shell-drawn one has its own state.
        Config.wallpaper.backend = "swww";
        Config.wallpaper.syncColors = true;
        ShellState.toggleWallpaper();
    }
}
