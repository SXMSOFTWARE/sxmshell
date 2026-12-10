import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> Widgets: the built-in widgets are one "SxMshell Defaults"
// row, not a row with buttons each; only third-party widgets get rows. Its
// button opens arrange mode with the side panel instead.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1000
    property int finishAt: 1600

    function find(item, name, out) {
        if (!item)
            return out;
        if (item.objectName === name && item.visible)
            out.push(item);
        for (const c of item.children || [])
            find(c, name, out);
        return out;
    }

    property Timer check: Timer {
        interval: 1100
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const c = w.contentItem;
            if (root.find(c, "defaultsRow", []).length !== 1)
                console.warn("no SxMshell Defaults row");
            const rows = root.find(c, "catalogRow", []);
            const third = Widgets.catalog.filter(e => !e.builtIn).length;
            if (rows.length !== third)
                console.warn("catalog rows:", rows.length, "third-party:", third);
            const add = root.find(c, "defaultsAdd", [])[0];
            if (!add)
                return console.warn("no add button on the defaults row");
            add.clicked();
            if (ShellState.settingsOpen)
                console.warn("settings still open");
            if (!Widgets.editing || !Widgets.drawerOnOpen)
                console.warn("arrange mode with the panel not opened");
            Widgets.editing = false;
        }
    }

    function run() {
        ShellState.openSettings("widgets");
    }
}
