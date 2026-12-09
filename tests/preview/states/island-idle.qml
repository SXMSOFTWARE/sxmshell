import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.services

// Nothing happening: the island shows the clock.
QtObject {
    property bool checked: false
    property int finishAt: 1300
    property int grabAt: 900

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-island");
            if (!w)
                return console.warn("no island window");
            if (w.islandState !== "idle")
                console.warn("expected idle island, got", w.islandState);
        }
    }

    function run() {
        Mpris.player.isPlaying = false;
        Notifications.clearAll();
    }
}
