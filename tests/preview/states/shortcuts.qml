import QtQuick
import Quickshell
import qs.core
import qs.services

// Shortcut guide (Super+/ or Super+F1): every bound key grouped, a search
// that narrows it, and an empty state. Ends on the full guide.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1400
    property int finishAt: 1900

    function guide() {
        return StubDesktop.windowByNamespace("sxmshell-shortcuts");
    }
    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        const kids = item.children || [];
        for (let i = 0; i < kids.length; i++) {
            const hit = find(kids[i], name);
            if (hit)
                return hit;
        }
        return null;
    }

    property Timer open: Timer {
        interval: 300
        running: true
        onTriggered: ShellState.toggleShortcuts()
    }
    property Timer search: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = root.guide();
            if (!w)
                return console.warn("no shortcut guide window");
            const box = root.find(w.contentItem, "shortcutSearch");
            if (!box)
                return console.warn("no shortcut search");
            box.text = "zzzz-none";
        }
    }
    property Timer clear: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            const box = root.find(root.guide().contentItem, "shortcutSearch");
            box.text = "";
        }
    }

    function run() {
    }
}
