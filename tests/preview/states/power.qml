import QtQuick
import Quickshell
import qs.config
import qs.core

// Super+Esc: lock, sleep, log out, restart, shut down. Restart and shut
// down need the same key twice; another key or the timeout disarms.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 500
    property int finishAt: 1500
    readonly property string poweroff: Config.session.poweroffCommand.join(" ")
    readonly property string reboot: Config.session.rebootCommand.join(" ")

    function menu() {
        return StubDesktop.windowByNamespace("sxmshell-power");
    }

    property Timer first: Timer {
        interval: 400
        running: true
        onTriggered: {
            const w = root.menu();
            if (!w || !w.open)
                return console.warn("power menu not open");
            w.trigger("poweroff");
            if (StubDesktop.detached.indexOf(root.poweroff) >= 0)
                console.warn("shut down on the first press");
            if (w.armed !== "poweroff")
                console.warn("not armed:", w.armed);
        }
    }
    property Timer other: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = root.menu();
            w.trigger("reboot");
            if (w.armed !== "reboot")
                console.warn("another action should re-arm:", w.armed);
            w.trigger("reboot");
            if (StubDesktop.detached.indexOf(root.reboot) < 0)
                console.warn("restart did not run:", JSON.stringify(StubDesktop.detached));
            if (StubDesktop.detached.indexOf(root.poweroff) >= 0)
                console.warn("shut down ran without its second press");
            if (ShellState.powerOpen)
                console.warn("menu still open after acting");
        }
    }
    property Timer lock: Timer {
        interval: 1200
        running: true
        onTriggered: {
            root.checked = true;
            ShellState.togglePower();
            root.menu().trigger("lock");
            if (!ShellState.locked)
                console.warn("lock is a single press and should lock");
        }
    }

    function run() {
        ShellState.togglePower();
    }
}
