import QtQuick
import Quickshell
import qs.core
import qs.services
import Quickshell.Io

// `loginctl lock-session` (and hypridle through it) locks with SxMlock: the
// shell answers our session's Lock signal from logind, not other sessions'.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 1600

    property Timer other: Timer {
        interval: 700
        running: true
        onTriggered: {
            if (ShellState.locked)
                console.warn("locked by another session's signal");
            // Now our own session's Lock.
            root.feed("/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Lock ()");
        }
    }
    property Timer mine: Timer {
        interval: 1200
        running: true
        onTriggered: {
            root.checked = true;
            if (!ShellState.locked)
                console.warn("Lock signal did not lock");
        }
    }

    function feed(line) {
        StubProcesses.outputs = [{
                match: "gdbus monitor",
                out: "(objectpath '/org/freedesktop/login1/session/_32',)\n" + line + "\n",
                delay: 100
            }].concat(StubProcesses.outputs.filter(o => o.match !== "gdbus monitor"));
        Session.logindWatch.running = false;
        Session.logindWatch.running = true;
    }

    function run() {
        feed("/org/freedesktop/login1/session/_35: org.freedesktop.login1.Session.Lock ()");
    }
}
