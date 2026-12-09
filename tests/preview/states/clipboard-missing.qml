import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services

// No cliphist: the picker says so and how to install it, with no warnings.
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
            if (Clipboard.available)
                console.warn("cliphist missing but still available");
        }
    }

    function run() {
        StubProcesses.outputs = [{ match: "cliphist list", missing: true, out: "" }].concat(StubProcesses.outputs);
        ShellState.toggleClipboard();
    }
}
