import QtQuick
import Quickshell
import qs.config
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
            // With the shell's password box, the fixes that need no
            // questions run through pkexec instead of a terminal.
            Config.system.privileged = "dialog";
            Maintenance.cleanCache();
            const run = StubDesktop.started[StubDesktop.started.length - 1] || "";
            // The fixed helper, never a shell line, goes to pkexec.
            if (run.indexOf("exec pkexec") < 0 || !run.endsWith("/usr/lib/sxmshell/sxm-maint " + StubDesktop.shellDir + "/scripts/sxm-maint.sh cache"))
                console.warn("dialog clean command:", run);
            Maintenance.mergePacnew();
            const merge = StubDesktop.detached[StubDesktop.detached.length - 1] || "";
            if (merge.indexOf("sudo pacdiff") < 0)
                console.warn("pacdiff is interactive and stays in the terminal:", merge);
            Config.system.privileged = "terminal";
        }
    }

    function run() {
        ShellState.openSettings("system");
    }
}
