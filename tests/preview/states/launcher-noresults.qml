import QtQuick
import Quickshell
import qs.core

// A search with no matches shows the cat's "no results" face.
QtObject {
    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property Timer check: Timer {
        interval: 700
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-launcher");
            if (!w)
                return console.warn("no launcher window");
            if (w.results.length !== 0)
                console.warn("expected no results, got", w.results.length);
            if (!w.emptyStateCat)
                console.warn("no-results state does not show the cat icon");
        }
    }

    function run() {
        ShellState.launcherOpen = true;
        StubDesktop.windowByNamespace("sxmshell-launcher").query = "qqzzxx";
    }
}
