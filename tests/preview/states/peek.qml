import QtQuick
import Quickshell
import qs.services

// One notification: the cat slides out of the corner with "+1" in its eye.
QtObject {
    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-mascot-peek");
            if (!w)
                return console.warn("no peek window");
            if (!w.visible)
                console.warn("peek window not visible");
            if (w.badge !== "+1")
                console.warn("expected +1 badge, got", w.badge);
        }
    }

    function run() {
        Notifications.clearAll();
        Notifications.unread = 0;
        CatMoments.peeking = false;
        StubDesktop.notify({ appName: "Discord", appIcon: "discord", summary: "Ece", body: "Akşam oyun?" });
    }
}
