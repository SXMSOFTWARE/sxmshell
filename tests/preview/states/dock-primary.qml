import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.integrations

// Two screens, the second one chosen as primary (Settings -> Displays): the
// dock moves to it instead of staying on the first screen.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1100
    property int finishAt: 1200

    function docks() {
        return StubDesktop.windows.filter(w => w.namespace === "sxmshell-dock");
    }

    property Timer second: Timer {
        interval: 500
        running: true
        onTriggered: {
            const s = Qt.createQmlObject('import Quickshell; ShellScreen { name: "HDMI-A-1"; width: 1920; height: 1080 }', root);
            Quickshell.screens.push(s);
            Config.displays.primary = "HDMI-A-1";
        }
    }
    property Timer check: Timer {
        interval: 900
        running: true
        onTriggered: {
            root.checked = true;
            if (Compositor.primaryScreen?.name !== "HDMI-A-1")
                console.warn("primary:", Compositor.primaryScreen?.name);
            const d = root.docks();
            if (d.length !== 1 || d[0].screen?.name !== "HDMI-A-1")
                console.warn("docks:", d.length, d.map(w => w.screen?.name).join());
        }
    }

    function run() {
        Config.dock.screens = "primary";
    }
}
