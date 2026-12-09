import QtQuick
import Quickshell
import qs.config
import qs.services

// A 3 s delay counts down on screen; grim runs only after it is gone.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 3900

    property Timer early: Timer {
        interval: 2500
        running: true
        onTriggered: {
            if (Screenshot.countdown !== 1)
                console.warn("countdown:", Screenshot.countdown);
            if (StubDesktop.started.some(c => c.indexOf("screenshot.sh") >= 0))
                console.warn("captured during the countdown");
        }
    }
    property Timer late: Timer {
        interval: 3800
        running: true
        onTriggered: {
            root.checked = true;
            if (!StubDesktop.started.some(c => c.indexOf("screenshot.sh screen") >= 0 && c.indexOf(" eDP-1 ") >= 0))
                console.warn("screen capture never ran:", JSON.stringify(StubDesktop.started));
        }
    }

    function run() {
        Config.screenshot.delay = 3;
        Screenshot.capture("screen");
    }
}
