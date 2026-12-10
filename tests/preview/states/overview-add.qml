import QtQuick
import Quickshell
import qs.config
import qs.core

// The "+" tile adds a workspace and keeps the overview open, so a window
// can be dragged onto it. The count is kept for next time.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1100
    property int finishAt: 1500

    function win() {
        return StubDesktop.windowByNamespace("sxmshell-overview");
    }

    property Timer add: Timer {
        interval: 700
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.win();
            if (!w || !w.open)
                return console.warn("overview not open");
            const before = w.data_.workspaces.length;
            w.addWorkspace();
            if (w.data_.workspaces.length !== before + 1)
                console.warn("no new tile:", before, w.data_.workspaces.length);
            if (!ShellState.overviewOpen)
                console.warn("overview closed");
            if (Config.workspaces.count !== before + 1)
                console.warn("count not kept:", Config.workspaces.count);
            if (w.selected !== before + 1)
                console.warn("new tile not selected:", w.selected);
        }
    }

    function run() {
        ShellState.toggleOverview();
    }
}
