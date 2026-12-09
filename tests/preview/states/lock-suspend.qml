import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Sleep with lockBeforeSleep: the suspend command runs only once the lock
// is confirmed (secure), never before.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000
    readonly property string suspend: Config.session.suspendCommand.join(" ")

    property Timer early: Timer {
        interval: 60
        running: true
        onTriggered: {
            if (StubDesktop.detached.indexOf(root.suspend) >= 0)
                console.warn("suspended before the lock was secure");
            if (!ShellState.locked)
                console.warn("suspend did not lock first");
        }
    }
    property Timer late: Timer {
        interval: 800
        running: true
        onTriggered: {
            root.checked = true;
            if (StubDesktop.detached.indexOf(root.suspend) < 0)
                console.warn("never suspended:", JSON.stringify(StubDesktop.detached));
        }
    }

    function run() {
        Session.suspend();
    }
}
