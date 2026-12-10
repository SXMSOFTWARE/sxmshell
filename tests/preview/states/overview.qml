import QtQuick
import Quickshell
import qs.core

// Super+Tab: every workspace with its windows in place. Arrows move,
// Enter goes there; clicking a window focuses it.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 800
    property int finishAt: 1300

    function win() {
        return StubDesktop.windowByNamespace("sxmshell-overview");
    }

    property Timer check: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = root.win();
            if (!w || !w.open)
                return console.warn("overview not open");
            if (w.data_.workspaces.length !== 5 || w.data_.workspaces[1].windows.length !== 2)
                return console.warn("workspaces:", JSON.stringify(w.data_.workspaces.map(x => x.windows.length)));
            if (w.selected !== 2)
                console.warn("starts on the active workspace:", w.selected);
        }
    }
    property Timer keys: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.win();
            w.move("right");
            w.move("right");
            w.go();
            if (StubDesktop.dispatched.indexOf("workspace 4") < 0)
                console.warn("dispatched:", JSON.stringify(StubDesktop.dispatched));
            if (ShellState.overviewOpen)
                console.warn("overview stayed open");
            ShellState.toggleOverview();
            w.focusWindow("0x2");
            if (StubDesktop.dispatched.indexOf("focuswindow address:0x2") < 0)
                console.warn("focus dispatch:", JSON.stringify(StubDesktop.dispatched));
        }
    }

    function run() {
        ShellState.toggleOverview();
    }
}
