import QtQuick
import Quickshell
import qs.core

// Settings -> Widgets: the lock screen "add" list opens over the page; the
// row keeps its height.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1100
    property int finishAt: 1500
    property real rowHeight: 0

    function find(item, pred) {
        if (!item)
            return null;
        if (pred(item))
            return item;
        for (const c of item.children || []) {
            const f = root.find(c, pred);
            if (f)
                return f;
        }
        return null;
    }

    property Timer open: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            if (!w)
                return console.warn("settings not open");
            const d = root.find(w.contentItem, i => i.hasOwnProperty("expanded") && i.hasOwnProperty("options") && i.options.length > 1);
            if (!d)
                return console.warn("no dropdown on the page");
            root.rowHeight = d.parent.height;
            d.expanded = true;
            Qt.callLater(() => {
                root.checked = true;
                if (d.height !== 32)
                    console.warn("dropdown grew:", d.height);
                if (d.parent.height !== root.rowHeight)
                    console.warn("row grew:", root.rowHeight, "->", d.parent.height);
            });
        }
    }

    function run() {
        ShellState.settingsPage = "widgets";
        ShellState.settingsOpen = true;
    }
}
