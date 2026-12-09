import QtQuick
import Quickshell
import qs.core
import qs.services

// Settings -> Displays: a changed mode goes out with hyprctl keyword
// monitor, then reverts by itself unless kept; Save writes the rules.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 2400

    function keywordRuns() {
        return StubDesktop.started.filter(c => c.indexOf("hyprctl keyword monitor") >= 0);
    }

    property Timer change: Timer {
        interval: 700
        running: true
        onTriggered: {
            if (!Displays.loaded || Displays.monitors.length !== 2)
                return console.warn("monitors:", Displays.monitors.length);
            Displays.set("eDP-1", "mode", "1920x1200@60.00");
            if (!Displays.dirty)
                console.warn("not dirty after a change");
            Displays.apply();
            const run = root.keywordRuns();
            if (run.length !== 1 || run[0].indexOf("eDP-1,1920x1200@60.00,0x0,1.5,vrr,1") < 0 || run[0].indexOf("HDMI-A-1") >= 0)
                console.warn("keyword run:", JSON.stringify(run));
            if (!Displays.confirming)
                console.warn("not waiting for keep");
            // Let the countdown run out.
            Displays.countdown = 1;
        }
    }
    property Timer reverted: Timer {
        interval: 2000
        running: true
        onTriggered: {
            root.checked = true;
            if (Displays.confirming)
                return console.warn("still confirming after the countdown");
            const run = root.keywordRuns();
            if (run.length !== 2 || run[1].indexOf("eDP-1,2880x1800@120.00,0x0,1.5,vrr,1") < 0)
                console.warn("revert run:", JSON.stringify(run));
            if (Displays.monitors[0].mode !== "2880x1800@120.00")
                console.warn("working copy not reverted:", Displays.monitors[0].mode);
            Displays.save();
            const save = StubDesktop.started.filter(c => c.indexOf("sxmshell-monitors.conf") >= 0);
            if (save.length !== 1 || save[0].indexOf("monitor = HDMI-A-1,3840x2160@60.00,1920x0,2") < 0)
                console.warn("save:", JSON.stringify(save));
        }
    }

    function run() {
        ShellState.openSettings("displays");
    }
}
