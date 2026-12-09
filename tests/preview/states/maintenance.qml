import QtQuick
import Quickshell
import qs.core
import qs.services

// Settings -> System -> Maintenance: orphans, the package cache, failed
// units and .pacnew files, each fixed in a terminal (sudo asks there).
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1000
    property int finishAt: 1100

    property Timer check: Timer {
        interval: 900
        running: true
        onTriggered: {
            root.checked = true;
            if (!Maintenance.checked)
                return console.warn("maintenance was not checked when the page opened");
            if (Maintenance.summary !== "3 orphans · 1.32 GiB in old packages · 1 failed unit · 1 .pacnew")
                console.warn("summary:", Maintenance.summary);
            Maintenance.removeOrphans();
            const last = StubDesktop.detached[StubDesktop.detached.length - 1] || "";
            if (last.indexOf("sudo pacman -Rns $(pacman -Qdtq)") < 0 || last.indexOf("-e sh -c") < 0)
                console.warn("orphans command:", last);
        }
    }

    function run() {
        ShellState.openSettings("system");
    }
}
