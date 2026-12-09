import QtQuick
import Quickshell
import qs.config
import qs.core

// identity "full": ink reveal on the launcher, drips on cards.
QtObject {
    property bool checked: false
    property int grabAt: 1400
    property int finishAt: 1500

    property Timer openLauncher: Timer {
        interval: 600
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-launcher");
            if (!w)
                return console.warn("no launcher window");
            if (!w.inkReveal)
                console.warn("launcher should reveal with ink in full identity");
            ShellState.launcherOpen = true;
        }
    }

    function run() {
        Config.identity.intensity = "full";
        ShellState.toggleControlCenter("main");
    }
}
