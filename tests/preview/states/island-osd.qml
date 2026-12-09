import QtQuick
import Quickshell
import qs.services

// Volume changed: the island shows a level bar.
QtObject {
    property bool checked: false
    property int finishAt: 1700
    property int grabAt: 1300

    property Timer check: Timer {
        interval: 1200
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-island");
            if (!w)
                return console.warn("no island window");
            if (w.islandState !== "osd")
                console.warn("expected osd island, got", w.islandState);
            if (Osd.kind !== "volume")
                console.warn("expected volume osd, got", Osd.kind);
        }
    }

    function run() {
        Notifications.clearAll();
        volume.start();
    }

    // After the OSD's start-up grace period.
    property Timer volume: Timer {
        interval: 1000
        onTriggered: Audio.setVolume(0.4)
    }
}
