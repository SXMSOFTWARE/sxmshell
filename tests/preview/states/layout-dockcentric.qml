import QtQuick
import Quickshell
import qs.config
import qs.core

// Dock layout: no top bar; the dock carries workspaces, status and the
// clock, and the control center opens from the bottom.
QtObject {
    property bool checked: false
    property int grabAt: 1100
    property int finishAt: 1200

    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            checked = true;
            if (StubDesktop.windowByNamespace("sxmshell-bar"))
                console.warn("dock layout should have no top bar");
            const d = StubDesktop.windowByNamespace("sxmshell-dock");
            if (!d)
                return console.warn("no dock");
            if (d.trailing.indexOf("clock") < 0)
                console.warn("dock has no clock:", JSON.stringify(d.trailing));
            if (LayoutManager.panelEdge !== "bottom")
                console.warn("panels should open from the bottom, got", LayoutManager.panelEdge);
            const cc = StubDesktop.windowByNamespace("sxmshell-controlcenter");
            if (!cc || !cc.barBottom)
                console.warn("control center not anchored to the bottom");
        }
    }

    function run() {
        Config.layout.id = "dockcentric";
        ShellState.toggleControlCenter("main");
    }
}
