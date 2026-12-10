import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.config
import qs.core
import qs.services

// Audio levels in the bar and in Cat Island while music plays: the bar
// section is added to the layout when bar.visualizer is on (not twice when
// the layout already has it), each place holds cava only while it shows,
// and nothing holds it once the music stops.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1000
    property int finishAt: 2400

    function find(item, name, out) {
        if (!item)
            return out;
        if (item.objectName === name && item.visible)
            out.push(item);
        for (const c of item.children)
            find(c, name, out);
        return out;
    }
    function all(name) {
        let out = [];
        for (const w of StubDesktop.windows)
            if (w.visible && w.contentItem)
                out = out.concat(root.find(w.contentItem, name, []));
        return out;
    }

    property Timer playing: Timer {
        interval: 800
        running: true
        onTriggered: {
            if (LayoutManager.sections("right")[0] !== "visualizer")
                console.warn("right side:", JSON.stringify(LayoutManager.sections("right")));
            const bar = root.all("barSpectrum");
            if (bar.length !== 1 || bar[0].width <= 0)
                console.warn("bar spectrum:", bar.length, bar.length ? bar[0].width : 0);
            if (root.all("islandSpectrum").length !== 1)
                console.warn("island spectrum:", root.all("islandSpectrum").length);
            if (Cava.users !== 2 || Cava.silent)
                console.warn("cava holders / silent:", Cava.users, Cava.silent);
        }
    }
    property Timer placed: Timer {
        interval: 1200
        running: true
        onTriggered: {
            // A layout that places it itself: kept there, not added again.
            Config.layout.overrides = { bar: { left: ["launcher", "visualizer", "workspaces"] } };
            Qt.callLater(() => {
                const right = LayoutManager.sections("right");
                const left = LayoutManager.sections("left");
                if (right.indexOf("visualizer") >= 0 || left.indexOf("visualizer") !== 1)
                    console.warn("placed by the layout:", JSON.stringify(left), JSON.stringify(right));
                Config.layout.overrides = {};
                // The music stops while the section stays in the bar.
                Mpris.player.isPlaying = false;
            });
        }
    }
    property Timer stopped: Timer {
        interval: 1600
        running: true
        onTriggered: {
            if (Cava.users !== 0)
                console.warn("cava held after the music stopped:", Cava.users);
            if (LayoutManager.sections("right")[0] !== "visualizer" || root.all("barSpectrum").length !== 0)
                console.warn("bar section should stay listed but hidden");
            Mpris.player.isPlaying = true;
            Config.bar.visualizer = "off";
        }
    }
    property Timer off: Timer {
        interval: 2000
        running: true
        onTriggered: {
            root.checked = true;
            if (LayoutManager.sections("right").indexOf("visualizer") >= 0 || root.all("barSpectrum").length !== 0)
                console.warn("still in the bar when off");
            if (Cava.users !== 1)
                console.warn("holders with only the island:", Cava.users);
            Mpris.player.isPlaying = false;
            Config.bar.visualizer = "always";
            Qt.callLater(() => {
                if (Cava.users !== 1 || root.all("barSpectrum").length !== 1)
                    console.warn("always, nothing playing:", Cava.users, root.all("barSpectrum").length);
                Config.bar.visualizer = "playing";
                Mpris.player.isPlaying = true;
            });
        }
    }

    function run() {
        Notifications.clearAll();
        Mpris.player.isPlaying = true;
    }
}
