import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// PAM starts but never asks (a hung module): after session.pamTimeout the
// conversation is aborted and the field takes input again.
QtObject {
    property bool checked: false
    property int grabAt: 2600
    property int finishAt: 2700

    property Timer type: Timer {
        interval: 400
        running: true
        onTriggered: StubDesktop.windowByNamespace("session-lock").typePassword("sxm")
    }
    property Timer check: Timer {
        interval: 2500
        running: true
        onTriggered: {
            checked = true;
            const s = StubDesktop.windowByNamespace("session-lock");
            if (!s)
                return console.warn("no lock surface");
            if (s.lock.busy)
                console.warn("still busy after the PAM timeout");
            if (s.statusText === "")
                console.warn("no message after the PAM timeout");
            if (!ShellState.locked)
                console.warn("unlocked without PAM success");
        }
    }

    function run() {
        StubDesktop.pamHang = true;
        Config.session.pamTimeout = 1;
        Session.lock();
    }
}
