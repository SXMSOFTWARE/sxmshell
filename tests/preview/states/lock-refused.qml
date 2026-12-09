import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// The compositor refuses the session lock (another locker holds it): the
// shell must not believe it is locked, and falls back to session.lockCommand.
QtObject {
    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            checked = true;
            if (ShellState.locked)
                console.warn("ShellState.locked still true after the lock was refused");
            const cmd = Config.session.lockCommand.join(" ");
            if (StubDesktop.detached.indexOf(cmd) < 0)
                console.warn("no fallback to lockCommand:", JSON.stringify(StubDesktop.detached));
        }
    }

    function run() {
        StubDesktop.refuseLock = true;
        Session.lock();
    }
}
