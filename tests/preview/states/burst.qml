import QtQuick
import Quickshell
import qs.services

// Ten notifications 50 ms apart: one peek, badge "9+", gone after the hold.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 4800
    property int starts: 0
    property int sent: 0

    property Connections c: Connections {
        target: CatMoments
        function onPeekingChanged() {
            if (CatMoments.peeking)
                root.starts++;
        }
    }

    property Timer sender: Timer {
        interval: 50
        repeat: true
        onTriggered: {
            StubDesktop.notify({ appName: "Build", summary: "Job " + root.sent, body: "done" });
            if (++root.sent >= 10)
                stop();
        }
    }

    property Timer during: Timer {
        interval: 900
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-mascot-peek");
            if (!w)
                return console.warn("no peek window");
            if (!w.visible)
                console.warn("peek window not visible during burst");
            if (w.badge !== "9+")
                console.warn("expected 9+ badge, got", w.badge);
            if (root.starts !== 1)
                console.warn("expected exactly one peek, got", root.starts);
        }
    }

    property Timer after: Timer {
        interval: 4100
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-mascot-peek");
            if (w && w.visible)
                console.warn("peek window still visible after the hold");
        }
    }

    function run() {
        Notifications.clearAll();
        Notifications.unread = 0;
        CatMoments.peeking = false;
        sender.start();
    }
}
