import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Focus: a session silences notifications, gives Silent back as it was
// when it ends (early or on time) and says so with notify-send.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 3200

    property Timer early: Timer {
        interval: 1100
        running: true
        onTriggered: {
            if (!Focus.active || !Config.notifications.dnd)
                console.warn("focus not on or not silent:", Focus.active, Config.notifications.dnd);
            if (Focus.remaining < 24 * 60 || Focus.remaining > 25 * 60)
                console.warn("remaining:", Focus.remaining);
            Focus.stop();
            if (Focus.active || Config.notifications.dnd)
                console.warn("stop left focus or silent on");
            // Runs out by itself.
            Focus.start(25);
            Focus.endsAt = Date.now() + 1000;
        }
    }
    property Timer ended: Timer {
        interval: 2600
        running: true
        onTriggered: {
            if (Focus.active)
                console.warn("focus still on after its end");
            if (Config.notifications.dnd)
                console.warn("silent not given back");
            if (!StubDesktop.detached.some(c => c.indexOf("notify-send") >= 0 && c.indexOf("Focus") >= 0))
                console.warn("no end notice:", JSON.stringify(StubDesktop.detached));
            // Silent already on before: it stays on.
            Config.notifications.dnd = true;
            Focus.start(25);
            Focus.stop();
            if (!Config.notifications.dnd)
                console.warn("stop turned off a Silent that was on before");
            root.checked = true;
        }
    }

    function run() {
        Notifications.clearAll();
        Config.notifications.dnd = false;
        Focus.start(25);
        ShellState.controlCenterOpen = true;
    }
}
