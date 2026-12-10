import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// At login the settings may load after the live wallpaper service has
// started: the remembered item must still start playing, and the picture
// stays drawn under it (so a player that fails leaves no empty screen).
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 1700

    property Timer check: Timer {
        interval: 1400
        running: true
        onTriggered: {
            root.checked = true;
            const plays = StubDesktop.started.filter(c => c.indexOf("live-wallpaper.sh play") >= 0);
            if (plays.length !== 1)
                console.warn("player started", plays.length, "times");
            const bg = StubDesktop.windows.filter(w => w.namespace === "sxmshell-background" && w.visible);
            if (bg.length === 0)
                console.warn("no picture under the live wallpaper");
        }
    }

    function run() {
        Config.wallpaper.backend = "shell";
        // As if read from the settings file after the service started.
        Config.wallpaper.live.current = { kind: "video", path: "/tmp/sea.mp4", title: "Sea", preview: "", supported: true };
    }
}
