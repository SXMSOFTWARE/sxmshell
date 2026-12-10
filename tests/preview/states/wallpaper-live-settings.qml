import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> Appearance -> Live wallpaper: the battery switch, what plays
// on every screen, and a row per screen with its own item; "Use the shared
// one" drops that screen's item and the players restart without it.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1100
    property int finishAt: 1800

    function find(item, name, out) {
        if (!item)
            return out;
        if (item.objectName === name && item.visible)
            out.push(item);
        for (const c of item.children)
            find(c, name, out);
        return out;
    }
    function button(item, text) {
        if (!item)
            return null;
        if (item.text === text && item.clicked !== undefined)
            return item;
        for (const c of item.children) {
            const b = button(c, text);
            if (b)
                return b;
        }
        return null;
    }

    property Timer check: Timer {
        interval: 900
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const rows = root.find(w.contentItem, "liveScreen", []);
            if (rows.length !== 1 || rows[0].label !== "HDMI-A-1" || rows[0].description !== "Slow nebula")
                console.warn("screen rows:", rows.map(r => r.label + ":" + r.description));
            const battery = root.find(w.contentItem, "liveBattery", [])[0];
            if (!battery)
                console.warn("no battery row");
            else
                w.pageFlick.contentY = Math.max(0, battery.mapToItem(w.pageFlick.contentItem, 0, 0).y - 300);
        }
    }
    // After the screenshot: drop the screen's own item.
    property Timer reset: Timer {
        interval: 1250
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const rows = root.find(w.contentItem, "liveScreen", []);
            const b = rows.length ? root.button(rows[0], "Use the shared one") : null;
            if (!b)
                return console.warn("no reset button");
            root.before = StubDesktop.started.length;
            b.clicked();
        }
    }
    property int before: 0
    property Timer after: Timer {
        interval: 1650
        running: true
        onTriggered: {
            root.checked = true;
            if (Object.keys(Config.wallpaper.live.screens).length !== 0)
                console.warn("screen item kept:", JSON.stringify(Config.wallpaper.live.screens));
            const runs = StubDesktop.started.slice(root.before).filter(c => c.indexOf("live-wallpaper.sh play") >= 0);
            if (runs.length !== 1 || runs[0].indexOf("play all linux-wallpaperengine") < 0 || runs[0].indexOf("nebula") >= 0)
                console.warn("restart without the screen's item:", JSON.stringify(runs));
            if (Config.wallpaper.live.current.title !== "Koi pond")
                console.warn("shared item lost:", JSON.stringify(Config.wallpaper.live.current));
        }
    }

    function run() {
        LiveWallpaper.outputs = ["DP-1", "HDMI-A-1"];
        const koi = { kind: "we", path: StubDesktop.repoDir + "/tests/preview/fixtures/workshop/2002", title: "Koi pond", preview: StubDesktop.repoDir + "/tests/preview/fixtures/workshop/2002/preview.jpg", supported: true };
        const nebula = { kind: "video", path: StubDesktop.repoDir + "/tests/preview/fixtures/workshop/2001/nebula.mp4", title: "Slow nebula", preview: StubDesktop.repoDir + "/tests/preview/fixtures/workshop/2001/preview.jpg", supported: true };
        Config.wallpaper.live.pauseOnBattery = false;
        LiveWallpaper.set(koi);
        LiveWallpaper.set(nebula, "HDMI-A-1");
        ShellState.openSettings("appearance");
    }
}
