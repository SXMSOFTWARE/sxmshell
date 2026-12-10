import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.config
import qs.core

// Right-click on a tray app: its menu in the shell's look, with a check,
// a submenu and Back; picking an entry triggers it in the app.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1500

    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children) {
            const f = find(c, name);
            if (f)
                return f;
        }
        return null;
    }
    function menu() {
        return StubDesktop.windowByNamespace("sxmshell-menu");
    }

    property Timer open: Timer {
        interval: 600
        running: true
        onTriggered: {
            const bar = StubDesktop.windowByNamespace("sxmshell-bar");
            const t = root.find(bar ? bar.contentItem : null, "trayItem");
            if (!t)
                return console.warn("no tray item in the bar");
            t.click(Qt.RightButton);
        }
    }
    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            const w = root.menu();
            if (!w || !w.visible)
                return console.warn("tray menu not open");
            if (w.rows.length !== 5)
                console.warn("rows:", w.rows.length);
            if (w.label(w.rows[0]) !== "Open Discord")
                console.warn("label:", w.label(w.rows[0]));
            if (w.checked(w.rows[1]) !== true)
                console.warn("check state:", w.checked(w.rows[1]));
        }
    }
    property Timer sub: Timer {
        interval: 1100
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.menu();
            w.activate(w.rows[3]);
            if (w.rows.length !== 2 || w.label(w.rows[0]) !== "Online")
                console.warn("submenu rows:", w.rows.length);
            w.activate(w.rows[0]);
            const item = SystemTray.items.values[0];
            if (item.triggered.join() !== "online")
                console.warn("triggered:", item.triggered.join());
            if (Menus.open)
                console.warn("menu still open");
            Menus.show(Quickshell.screens[0], 1700, 40, [{ label: "x" }]);
            Menus.showHandle(Quickshell.screens[0], 1700, 40, item.menu);
        }
    }

    function run() {
    }
}
