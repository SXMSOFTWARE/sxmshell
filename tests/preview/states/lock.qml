import QtQuick
import Quickshell
import qs.core
import qs.services

// SxMlock: Super+L locks; a wrong password shows an error and stays locked
// (screenshot), the right one ("sxm" in the PAM stub) unlocks.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 2600
    property int step: 0

    function surface() {
        return StubDesktop.windowByNamespace("session-lock");
    }

    property Timer t: Timer {
        interval: 400
        repeat: true
        running: true
        onTriggered: {
            root.step++;
            const s = root.surface();
            if (root.step === 1) {
                if (!ShellState.locked)
                    console.warn("Session.lock() did not lock");
                if (!s)
                    return console.warn("no lock surface");
                s.typePassword("hunter2");
            } else if (root.step === 2) {
                if (!s)
                    return console.warn("lock surface gone after a wrong password");
                if (!ShellState.locked)
                    console.warn("unlocked with a wrong password");
                if (s.statusText.indexOf("Wrong") < 0)
                    console.warn("no wrong-password message:", s.statusText);
                if (s.passwordLength !== 0)
                    console.warn("password not cleared after a failed attempt");
            } else if (root.step === 4) {
                s.typePassword("sxm");
            } else if (root.step === 5) {
                if (ShellState.locked)
                    console.warn("still locked after the right password");
                if (root.surface())
                    console.warn("lock surface still mapped after unlock");
                root.checked = true;
                running = false;
            }
        }
    }

    function run() {
        Session.lock();
    }
}
