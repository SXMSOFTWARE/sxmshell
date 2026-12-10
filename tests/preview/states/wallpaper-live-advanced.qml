import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services
import Quickshell.Services.UPower
import "../../../core/LiveWallpaper.js" as L

// Live wallpapers, the advanced parts: video thumbnails are asked for in
// the cache; each screen can play its own item; fps/mute/pause changes restart
// the players at once; a scene's preview sets the colors; on battery the
// players stop and the item's still picture shows, and they come back on
// mains.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2900
    property int finishAt: 3100

    function picker() {
        return StubDesktop.windowByNamespace("sxmshell-wallpaper");
    }
    function last(word) {
        return StubDesktop.started.filter(c => c.indexOf(word) >= 0).pop() ?? "";
    }
    function item(title) {
        return LiveWallpaper.items.find(i => i.title === title);
    }

    property Timer thumbs: Timer {
        interval: 900
        running: true
        onTriggered: {
            const v = root.item("harbour-night");
            const want = L.thumbFor("/home/sxm/Videos/Wallpapers/harbour-night.webm", Paths.cache + "/live-thumbs");
            // Its preview waits until live-thumbs.sh reports the file (the stub
            // reports another one), so no broken image shows meanwhile.
            if (!v || v.thumb !== want || v.preview !== "")
                console.warn("video thumb/preview:", v ? v.thumb + " / " + v.preview : "none", "want", want);
            const run = root.last("live-thumbs.sh");
            if (run.indexOf("/home/sxm/Videos/Wallpapers/harbour-night.webm " + want) < 0)
                console.warn("thumbnail job:", run);
            if (run.indexOf("workshop/2001/nebula.mp4") >= 0)
                console.warn("a workshop video with its own preview got a thumbnail job:", run);
        }
    }
    property Timer perScreen: Timer {
        interval: 1100
        running: true
        onTriggered: {
            LiveWallpaper.outputs = ["DP-1", "HDMI-A-1"];
            const w = root.picker();
            if (!w || w.liveTargets === undefined || JSON.stringify(w.liveTargets) !== JSON.stringify(["", "DP-1", "HDMI-A-1"]))
                console.warn("screen choice in the picker:", w ? JSON.stringify(w.liveTargets) : "no picker");
            Config.wallpaper.syncColors = true;
            w.setLive(LiveWallpaper.items.indexOf(root.item("Koi pond")));
            if (Config.theme.wallpaper.indexOf("workshop/2002/preview.jpg") < 0)
                console.warn("colors do not follow the scene:", Config.theme.wallpaper);
            if (root.last("matugen image").indexOf("workshop/2002/preview.jpg") < 0)
                console.warn("matugen not run on the preview:", root.last("matugen image"));
            w.liveTarget = "HDMI-A-1";
            w.setLive(LiveWallpaper.items.indexOf(root.item("Slow nebula")));
            if ((Config.wallpaper.live.screens["HDMI-A-1"] ?? {}).title !== "Slow nebula" || Config.wallpaper.live.current.title !== "Koi pond")
                console.warn("not remembered:", JSON.stringify(Config.wallpaper.live.screens), JSON.stringify(Config.wallpaper.live.current));
            if (Config.theme.wallpaper.indexOf("workshop/2002/preview.jpg") < 0)
                console.warn("one screen's item changed the colors:", Config.theme.wallpaper);
            root.before = StubDesktop.started.length;
            Qt.callLater(() => Config.wallpaper.live.fps = 24);
        }
    }
    property int before: 0
    property Timer restart: Timer {
        interval: 1800
        running: true
        onTriggered: {
            // A play still running holds the next one back: the per-screen
            // play comes first, then exactly one restart for the new fps.
            const runs = StubDesktop.started.slice(root.before).filter(c => c.indexOf("live-wallpaper.sh play") >= 0);
            const perScreen = /live-wallpaper\.sh play DP-1 linux-wallpaperengine .*--fps 30 --screen-root DP-1 --bg \S+workshop\/2002 :: HDMI-A-1 mpvpaper .* HDMI-A-1 \S+nebula\.mp4$/;
            if (runs.length !== 2 || !perScreen.test(runs[0]) || runs[1].indexOf("--fps 24") < 0 || runs[1].indexOf(":: HDMI-A-1 mpvpaper") < 0)
                console.warn("per-screen play, then one fps restart:", JSON.stringify(runs));
            root.before = StubDesktop.started.length;
            UPower.onBattery = true;
            Config.wallpaper.live.pauseOnBattery = true;
        }
    }
    property Timer battery: Timer {
        interval: 2300
        running: true
        onTriggered: {
            const runs = StubDesktop.started.slice(root.before);
            if (!runs.some(c => c.indexOf("live-wallpaper.sh stop") >= 0))
                console.warn("players not stopped on battery:", JSON.stringify(runs));
            if (!runs.some(c => /\/wallpaper\.sh \S+workshop\/2002\/preview\.jpg/.test(c)))
                console.warn("still picture not shown:", JSON.stringify(runs));
            if (!LiveWallpaper.paused || !LiveWallpaper.playing)
                console.warn("paused/playing:", LiveWallpaper.paused, LiveWallpaper.playing);
            root.before = StubDesktop.started.length;
            UPower.onBattery = false;
        }
    }
    property Timer mains: Timer {
        interval: 2700
        running: true
        onTriggered: {
            const runs = StubDesktop.started.slice(root.before).filter(c => c.indexOf("live-wallpaper.sh play") >= 0);
            if (runs.length !== 1)
                console.warn("players not back on mains:", JSON.stringify(runs));
            root.checked = true;
        }
    }

    function run() {
        Config.wallpaper.live.pauseOnBattery = false;
        ShellState.toggleWallpaper();
        Qt.callLater(() => {
            const w = root.picker();
            if (w)
                w.mode = "live";
        });
    }
}
