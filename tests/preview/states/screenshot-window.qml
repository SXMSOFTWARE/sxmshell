import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Window capture: the bar closes, slurp gets only the windows on screen,
// and the result is announced with the file.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            root.checked = true;
            if (ShellState.screenshotOpen)
                console.warn("bar still open");
            const run = StubDesktop.started.filter(c => c.indexOf("screenshot.sh window") >= 0);
            if (run.length !== 1)
                return console.warn("capture runs:", JSON.stringify(StubDesktop.started));
            if (run[0].indexOf("40,60 1000x720 kitty\n1080,60 800x960 Firefox ") < 0 || run[0].indexOf("elsewhere") >= 0)
                console.warn("window boxes:", run[0]);
            if (run[0].indexOf("/Pictures/Screenshots/Screenshot_") < 0 || !run[0].endsWith(" 1 "))
                console.warn("file / copy / editor args:", run[0]);
            const note = StubDesktop.detached.filter(c => c.indexOf("notify-send") >= 0);
            if (note.length !== 1 || note[0].indexOf("Copied and saved") < 0)
                console.warn("notification:", JSON.stringify(note));
            if (Screenshot.busy || Screenshot.lastFile.indexOf("Screenshot_2026-12-09") < 0)
                console.warn("busy / lastFile:", Screenshot.busy, Screenshot.lastFile);
        }
    }

    function run() {
        ShellState.toggleScreenshot();
        Screenshot.capture("window");
    }
}
