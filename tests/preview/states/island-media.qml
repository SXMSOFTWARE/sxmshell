import QtQuick
import Quickshell
import qs.services

// Music playing: the island turns into a player; clicking expands it.
QtObject {
    property bool checked: false
    property int finishAt: 1700
    property int grabAt: 1300

    property Timer check: Timer {
        interval: 600
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-island");
            if (!w)
                return console.warn("no island window");
            if (w.islandState !== "media")
                console.warn("expected media island, got", w.islandState);
            w.expanded = true;
        }
    }

    function run() {
        Notifications.clearAll();
    }
}
