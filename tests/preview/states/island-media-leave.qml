import QtQuick
import Quickshell
import qs.services

// Music playing, the island expanded by a click: the pointer leaving it
// folds it back (after a moment); coming back in time keeps it open.
QtObject {
    property bool checked: false
    property int finishAt: 2600
    property int grabAt: 2400

    function island() {
        return StubDesktop.windowByNamespace("sxmshell-island");
    }

    property Timer open: Timer {
        interval: 600
        running: true
        onTriggered: {
            const w = island();
            if (!w)
                return console.warn("no island window");
            w.expanded = true;
            w.pointerOver(true);
            w.pointerOver(false);
            w.pointerOver(true);
        }
    }
    property Timer back: Timer {
        interval: 1500
        running: true
        onTriggered: {
            const w = island();
            if (!w.expanded)
                console.warn("folded although the pointer came back");
            w.pointerOver(false);
        }
    }
    property Timer left: Timer {
        interval: 2300
        running: true
        onTriggered: {
            checked = true;
            if (island().expanded)
                console.warn("still expanded after the pointer left");
        }
    }

    function run() {
        Notifications.clearAll();
    }
}
