import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.themes

// Music playing: the island keeps the clock in sight and stays between the
// bar's side groups; a click opens the player (with the clock), it does not
// pause the music.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1250
    property int finishAt: 2000

    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name && item.visible)
            return item;
        for (const c of item.children) {
            const hit = find(c, name);
            if (hit)
                return hit;
        }
        return null;
    }
    function island() {
        return StubDesktop.windowByNamespace("sxmshell-island");
    }

    property Timer compact: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = root.island();
            if (!w)
                return console.warn("no island window");
            if (w.islandState !== "media")
                return console.warn("expected media island, got", w.islandState);
            if (!root.find(w.contentItem, "islandMediaClock"))
                console.warn("no clock on the playing island");
            // The bar's side groups leave 520 px in the middle.
            const name = w.modelData.name;
            const mid = w.width / 2;
            ShellState.setBarReach(name, mid - 260, mid + 260);
        }
    }
    property Timer squeezed: Timer {
        interval: 1000
        running: true
        onTriggered: {
            const w = root.island();
            const room = 520 - 2 * Theme.spacing.sm;
            if (w.targetWidth > room + 0.5)
                console.warn("island is " + w.targetWidth + " px, the bar leaves " + room);
            if (w.viewWidth + 2 * Theme.spacing.lg > w.targetWidth + 0.5)
                console.warn("media view needs " + (w.viewWidth + 2 * Theme.spacing.lg) + " px, island is " + w.targetWidth);
            expand.start();
        }
    }
    property Timer expand: Timer {
        interval: 400
        onTriggered: root.island().expanded = true
    }
    property Timer open: Timer {
        interval: 1700
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.island();
            if (!root.find(w.contentItem, "islandMediaClockLarge"))
                console.warn("no clock in the open player");
            if (!Media.playing)
                console.warn("opening the player paused the music");
        }
    }

    function run() {
        Notifications.clearAll();
    }
}
