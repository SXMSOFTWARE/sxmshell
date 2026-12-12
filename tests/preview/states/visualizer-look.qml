import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> Layout -> Audio visualizer: rainbow colours and peak caps on
// every visualizer, and a new smoothing starts cava again with it. Ends on
// those settings, with the bar's visualizer in rainbow above.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2400
    property int finishAt: 2700

    function cavaRuns() {
        return StubDesktop.started.filter(c => c.indexOf("exec cava -p") >= 0);
    }
    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = root.find(c, name);
            if (f)
                return f;
        }
        return null;
    }

    property Timer smoothing: Timer {
        interval: 900
        running: true
        onTriggered: {
            const before = root.cavaRuns().length;
            if (before === 0)
                return console.warn("cava did not start for the bar");
            if (root.cavaRuns()[before - 1].indexOf("noise_reduction = 77") < 0)
                console.warn("default smoothing not 77:", root.cavaRuns()[before - 1]);
            Config.visualizer.smoothing = "silky";
        }
    }
    property Timer restarted: Timer {
        interval: 1500
        running: true
        onTriggered: {
            const r = root.cavaRuns();
            if (r[r.length - 1].indexOf("noise_reduction = 88") < 0)
                console.warn("cava not started again with silky smoothing:", r[r.length - 1]);
            ShellState.openSettings("layout");
        }
    }
    property Timer page: Timer {
        interval: 2100
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const row = root.find(w?.contentItem, "visualizerColors");
            if (!row)
                return console.warn("no visualizer colours row in Layout");
            const p = row.mapToItem(w.pageFlick.contentItem, 0, 0);
            w.pageFlick.contentY = Math.max(0, Math.min(w.pageFlick.contentHeight - w.pageFlick.height, p.y - 200));
        }
    }

    function run() {
        Config.bar.visualizer = "always";
        Config.bar.visualizerLook = "bars";
        Config.visualizer.colors = "rainbow";
        Config.visualizer.peaks = true;
    }
}
