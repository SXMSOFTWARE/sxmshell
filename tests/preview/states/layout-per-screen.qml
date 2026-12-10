import QtQuick
import Quickshell
import qs.config
import qs.core

// layout.screens: the main layout stays the Cat Island, but this screen
// (DP-1) is given the frame layout, so it gets a frame and a strip bar
// and no dock or island.
QtObject {
    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            checked = true;
            if (LayoutManager.id !== "catisland")
                console.warn("main layout changed:", LayoutManager.id);
            if (LayoutManager.layoutIdFor("DP-1") !== "frame")
                console.warn("DP-1 layout:", LayoutManager.layoutIdFor("DP-1"));
            if (!StubDesktop.windowByNamespace("sxmshell-frame"))
                console.warn("no frame window on DP-1");
            if (StubDesktop.windowByNamespace("sxmshell-dock"))
                console.warn("DP-1 should have no dock");
            if (StubDesktop.windowByNamespace("sxmshell-island"))
                console.warn("DP-1 should have no island");
            const bar = StubDesktop.windowByNamespace("sxmshell-bar");
            if (!bar)
                console.warn("DP-1 needs the bar");
            else if (bar.floating)
                console.warn("frame bar should be a strip");
        }
    }

    function run() {
        Config.layout.screens = { "DP-1": "frame" };
    }
}
