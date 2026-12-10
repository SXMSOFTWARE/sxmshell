import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// wallpaper.backend "shell": the shell draws the picture itself, so no
// swww/awww or hyprpaper is started and a new pick shows right away.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 1600

    function lake() {
        return StubDesktop.repoDir + "/tests/preview/fixtures/pictures/lake.jpg";
    }
    function bg() {
        return StubDesktop.windowByNamespace("sxmshell-background");
    }

    property Timer first: Timer {
        interval: 600
        running: true
        onTriggered: {
            const w = root.bg();
            if (!w)
                return console.warn("no background window");
            if (w.showing.indexOf("sxm-default.jpg") < 0)
                console.warn("first picture:", w.showing);
            Wallpaper.set(root.lake());
        }
    }
    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.bg();
            if (w.showing !== "file://" + root.lake())
                console.warn("after set:", w.showing);
            if (Config.theme.wallpaper !== root.lake())
                console.warn("not saved:", Config.theme.wallpaper);
            const runs = StubDesktop.started.filter(c => c.indexOf("wallpaper.sh") >= 0 || c.indexOf("swww img") >= 0);
            if (runs.length)
                console.warn("a daemon was started:", JSON.stringify(runs));
        }
    }

    function run() {
        Config.wallpaper.backend = "shell";
        Config.theme.wallpaper = "";
        Wallpaper.refresh();
    }
}
