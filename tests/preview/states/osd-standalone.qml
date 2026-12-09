import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Minimal layout has no island: a volume change shows a level pill at the
// bottom centre instead. Back on the Cat Island the pill stays away.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 2600

    function pill() {
        return StubDesktop.windowByNamespace("sxmshell-osd");
    }

    property Timer volume: Timer {
        interval: 1000
        onTriggered: Audio.setVolume(0.4)
    }
    property Timer check: Timer {
        interval: 1600
        running: true
        onTriggered: {
            const w = root.pill();
            if (!w)
                return console.warn("no osd window");
            if (!w.visible)
                console.warn("osd window hidden in the minimal layout");
            if (Math.round(w.y + w.height) !== StubDesktop.screenHeight - 48)
                console.warn("osd bottom at", w.y + w.height, "expected", StubDesktop.screenHeight - 48);
            Config.layout.id = "catisland";
            again.start();
        }
    }
    property Timer again: Timer {
        interval: 400
        onTriggered: Audio.setVolume(0.6)
    }
    property Timer island: Timer {
        interval: 2400
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.pill();
            if (w && w.visible)
                console.warn("osd window shown while the island is there");
            if (!Osd.active)
                console.warn("second change did not reach the osd");
        }
    }

    function run() {
        Notifications.clearAll();
        Config.layout.id = "minimal";
        volume.start();
    }
}
