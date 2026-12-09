import QtQuick
import Quickshell
import qs.config
import qs.core

// Frame layout: a strip bar on top, a rounded frame around the screen,
// no dock and no island.
QtObject {
    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            checked = true;
            if (!StubDesktop.windowByNamespace("sxmshell-frame"))
                console.warn("no frame window");
            if (StubDesktop.windowByNamespace("sxmshell-dock"))
                console.warn("frame layout should have no dock");
            if (StubDesktop.windowByNamespace("sxmshell-island"))
                console.warn("frame layout should have no island");
            if (!StubDesktop.windowByNamespace("sxmshell-bar"))
                console.warn("frame layout needs the bar");
        }
    }

    function run() {
        Config.layout.id = "frame";
    }
}
