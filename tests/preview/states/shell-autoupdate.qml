import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.services

// An update is found with "Install by itself" on (the default): it is
// installed without a click, a notification says what changed, and the
// shell reloads.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2600
    property int finishAt: 3000

    function run() {
        ShellState.settingsPage = "about";
        ShellState.settingsOpen = true;
        ShellUpdate.check();
    }

    property Timer look: Timer {
        interval: 2400
        running: true
        onTriggered: {
            root.checked = true;
            if (!Config.shellUpdates.auto)
                console.warn("auto is off by default");
            if (!StubDesktop.started.some(c => c.indexOf("self-update.sh apply") >= 0))
                console.warn("not installed by itself");
            if (ShellUpdate.applied !== "5c49a59..9e8d7c6")
                console.warn("applied:", ShellUpdate.applied);
            const note = StubDesktop.detached.find(c => c.indexOf("notify-send") >= 0 && c.indexOf("SxMshell updated") >= 0);
            if (!note || note.indexOf("Hot corners") < 0)
                console.warn("notification:", note);
            if (StubDesktop.detached.some(c => c.indexOf("SxMshell update available") >= 0))
                console.warn("asked for a click as well");
            if (StubDesktop.reloads !== 1)
                console.warn("reloads:", StubDesktop.reloads);
        }
    }
}
