import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Super+W -> Live: videos from the folder and Wallpaper Engine items from
// Steam's workshop. A scene starts linux-wallpaperengine on the screen, a
// video item mpvpaper; a Windows program is listed but cannot be picked;
// setting a picture stops the live one.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 2600

    function picker() {
        return StubDesktop.windowByNamespace("sxmshell-wallpaper");
    }
    function lastLive() {
        return StubDesktop.started.filter(c => c.indexOf("live-wallpaper.sh") >= 0).pop() ?? "";
    }

    property Timer scene: Timer {
        interval: 900
        running: true
        onTriggered: {
            const w = root.picker();
            if (!w || w.mode !== "live")
                return console.warn("picker not in live mode:", w ? w.mode : "none");
            const titles = LiveWallpaper.items.map(i => i.title);
            if (JSON.stringify(titles) !== JSON.stringify(["harbour-night", "rain-on-glass", "Slow nebula", "Koi pond", "Clock face", "Desktop game"]))
                console.warn("items:", JSON.stringify(titles));
            w.setLive(titles.indexOf("Koi pond"));
            const run = root.lastLive();
            if (run.indexOf("play all linux-wallpaperengine --silent --fps 30 --screen-root DP-1 --bg ") < 0 || !run.endsWith("/workshop/2002"))
                console.warn("scene command:", run);
        }
    }
    property Timer refused: Timer {
        interval: 1100
        running: true
        onTriggered: {
            const before = StubDesktop.started.length;
            root.picker().setLive(LiveWallpaper.items.findIndex(i => i.title === "Desktop game"));
            if (StubDesktop.started.length !== before)
                console.warn("a Windows program was started:", root.lastLive());
            if (LiveWallpaper.current.title !== "Koi pond")
                console.warn("current:", JSON.stringify(LiveWallpaper.current));
        }
    }
    property Timer video: Timer {
        interval: 1600
        running: true
        onTriggered: {
            root.picker().setLive(LiveWallpaper.items.findIndex(i => i.title === "Slow nebula"));
            const run = root.lastLive();
            if (run.indexOf("play all mpvpaper -p -o no-audio loop-file=inf panscan=1.0 hwdec=auto DP-1 ") < 0 || !run.endsWith("/workshop/2001/nebula.mp4"))
                console.warn("video command:", run);
            if (Config.wallpaper.live.current.path !== LiveWallpaper.current.path)
                console.warn("not remembered for the next login:", JSON.stringify(Config.wallpaper.live.current));
        }
    }
    property Timer picture: Timer {
        interval: 2000
        running: true
        onTriggered: {
            Wallpaper.set(StubDesktop.repoDir + "/tests/preview/fixtures/pictures/dunes.jpg", "0.5,0.5");
            if (root.lastLive().indexOf("live-wallpaper.sh stop") < 0)
                console.warn("a picture did not stop the live wallpaper:", root.lastLive());
            if (LiveWallpaper.current.path !== undefined || Config.wallpaper.live.current.path !== undefined)
                console.warn("live still recorded:", JSON.stringify(LiveWallpaper.current));
            root.checked = true;
        }
    }

    function run() {
        ShellState.toggleWallpaper();
        Qt.callLater(() => {
            const w = root.picker();
            if (w)
                w.mode = "live";
        });
    }
}
