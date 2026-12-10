import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Arrange mode: a full-screen layer over the widgets with outlines, a
// grid and the toolbar; leaving it takes the layer away again.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1100
    property int finishAt: 1500

    property Timer edit: Timer {
        interval: 700
        running: true
        onTriggered: {
            Widgets.add("org.sxmshell.clock", "DP-1");
            Widgets.add("org.sxmshell.system", "DP-1");
            Widgets.add("org.sxmshell.media", "DP-1");
            Widgets.editing = true;
        }
    }
    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            if (!StubDesktop.windowByNamespace("sxmshell-widgets-edit"))
                console.warn("no edit layer");
        }
    }
    property Timer leave: Timer {
        interval: 1300
        running: true
        onTriggered: {
            Widgets.editing = false;
            gone.start();
        }
    }
    // Windows go away on the next turn of the event loop.
    property Timer gone: Timer {
        interval: 150
        onTriggered: {
            root.checked = true;
            if (StubDesktop.windowByNamespace("sxmshell-widgets-edit"))
                console.warn("edit layer still there");
        }
    }

    function run() {
        Notifications.clearAll();
    }
}
