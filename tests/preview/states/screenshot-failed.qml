import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// grim missing: the capture ends, says why and how to install it.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 700
    property int finishAt: 800

    property Timer check: Timer {
        interval: 600
        running: true
        onTriggered: {
            root.checked = true;
            const note = StubDesktop.detached.filter(c => c.indexOf("notify-send") >= 0);
            if (note.length !== 1 || note[0].indexOf("Screenshot failed grim is not installed") < 0 || note[0].indexOf("pacman -S grim slurp") < 0)
                console.warn("notification:", JSON.stringify(note));
            if (Screenshot.busy)
                console.warn("still busy");
        }
    }

    function run() {
        StubProcesses.outputs = [{ match: "screenshot.sh", code: 3, err: "grim is not installed\n", out: "" }].concat(StubProcesses.outputs);
        Screenshot.capture("region");
    }
}
