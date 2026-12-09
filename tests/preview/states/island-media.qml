import QtQuick
import Quickshell
import qs.services
import qs.themes

// Music playing: the island turns into a player; clicking expands it.
QtObject {
    property bool checked: false
    property int finishAt: 2000
    property int grabAt: 1300

    // The view's content plus the island's side padding must fit the island
    // body, which clips: otherwise art and play button are cut off.
    function fits(w, what) {
        const need = w.viewWidth + 2 * Theme.spacing.lg;
        if (!(need <= w.islandWidth + 0.5))
            console.warn(what + " media view needs " + need + " px, island is " + w.islandWidth);
    }

    property Timer checkExpanded: Timer {
        interval: 1600
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-island");
            if (w)
                fits(w, "expanded");
        }
    }

    property Timer check: Timer {
        interval: 600
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-island");
            if (!w)
                return console.warn("no island window");
            if (w.islandState !== "media")
                console.warn("expected media island, got", w.islandState);
            fits(w, "compact");
            w.expanded = true;
        }
    }

    function run() {
        Notifications.clearAll();
    }
}
