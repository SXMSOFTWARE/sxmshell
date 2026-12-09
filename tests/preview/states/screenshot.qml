import QtQuick
import Quickshell
import qs.core

// Super+Shift+S: the capture bar with its modes and sticky options.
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
            const w = StubDesktop.windowByNamespace("sxmshell-screenshot");
            if (!w || !w.open)
                console.warn("screenshot bar not open");
        }
    }

    function run() {
        ShellState.toggleScreenshot();
    }
}
