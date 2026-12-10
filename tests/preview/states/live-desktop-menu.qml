import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// A live wallpaper playing: the shell's background is hidden (the player
// draws there), yet a right-click on the desktop still opens its menu.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1200
    property int finishAt: 1400

    property Timer click: Timer {
        interval: 700
        running: true
        onTriggered: {
            if (!LiveWallpaper.playing)
                console.warn("live wallpaper not playing");
            const d = StubDesktop.windows.filter(w => w.namespace === "sxmshell-desktop" && w.visible);
            if (d.length === 0)
                return console.warn("no desktop click layer while a live wallpaper plays");
            d[0].rightClick(420, 300);
        }
    }
    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            const m = StubDesktop.windowByNamespace("sxmshell-menu");
            if (!m || !m.visible || !Menus.open)
                console.warn("desktop menu did not open");
        }
    }

    function run() {
        Config.wallpaper.backend = "shell";
        LiveWallpaper.set({ kind: "video", path: "/tmp/sea.mp4", title: "Sea", supported: true });
    }
}
