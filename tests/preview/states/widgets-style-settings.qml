import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> Widgets with a visualizer opened: card style and opacity
// for every widget, then its own settings; notes' saved text stays hidden.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 1500
    property string viz: ""

    property Timer open: Timer {
        interval: 800
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const page = w ? w.pageLoader.item : null;
            if (!page)
                return console.warn("no widgets page");
            Widgets.add("org.sxmshell.notes", "DP-1");
            root.viz = Widgets.add("org.sxmshell.visualizer", "DP-1");
            Widgets.setStyle(root.viz, "glass", 0.8);
            page.open = root.viz;
        }
    }
    property Timer check: Timer {
        interval: 1100
        running: true
        onTriggered: {
            root.checked = true;
            const i = Config.widgets.instances.find(x => x.id === root.viz);
            if (i.style !== "glass" || i.opacity !== 0.8)
                console.warn("style not stored:", JSON.stringify(i));
        }
    }

    function run() {
        ShellState.openSettings("widgets");
    }
}
