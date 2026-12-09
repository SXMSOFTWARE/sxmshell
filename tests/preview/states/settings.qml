import QtQuick
import Quickshell
import qs.core

// Settings opens on Appearance from Super+, (ShellState.toggleSettings).
QtObject {
    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property Timer check: Timer {
        interval: 700
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            if (!w)
                return console.warn("no settings window");
            if (!w.open)
                console.warn("settings window not open");
            if (w.current.id !== "appearance")
                console.warn("expected appearance page, got", w.current.id);
            if (w.pageLoader.status !== Loader.Ready)
                console.warn("appearance page did not load:", w.pageLoader.status);
        }
    }

    function run() {
        ShellState.toggleSettings();
    }
}
