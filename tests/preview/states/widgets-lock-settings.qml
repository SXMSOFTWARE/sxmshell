import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> Widgets -> Lock screen: only built-in widgets meant for the
// lock screen can be added; each has a slot and a style.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1400
    property int finishAt: 1600

    function find(item, name, out) {
        if (!item)
            return out;
        if (item.objectName === name && item.visible)
            out.push(item);
        for (const c of item.children)
            find(c, name, out);
        return out;
    }

    property Timer add: Timer {
        interval: 800
        running: true
        onTriggered: {
            if (Widgets.addLock("org.example.hello", "left") !== "")
                console.warn("a third-party widget was put on the lock screen");
            const ids = Widgets.lockCatalog.map(e => e.id);
            if (ids.indexOf("org.example.hello") >= 0 || ids.indexOf("org.sxmshell.clock") < 0)
                console.warn("lock catalog:", JSON.stringify(ids));
            const a = Widgets.addLock("org.sxmshell.calendar", "left");
            Widgets.addLock("org.sxmshell.media", "bottom-right");
            Widgets.setLockSlot(a, "top-left");
            Widgets.setLockStyle(a, "card", 0.6);
        }
    }
    property Timer check: Timer {
        interval: 1200
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const rows = root.find(w.contentItem, "lockRow", []);
            if (rows.length !== 2)
                console.warn("lock rows:", rows.length);
            const cal = Config.widgets.lock.find(i => i.widget === "org.sxmshell.calendar");
            if (!cal || cal.slot !== "top-left" || cal.style !== "card" || cal.opacity !== 0.6)
                console.warn("calendar lock entry:", JSON.stringify(cal));
            if (rows.length)
                w.pageFlick.contentY = Math.max(0, rows[0].mapToItem(w.pageFlick.contentItem, 0, 0).y - 120);
        }
    }

    function run() {
        ShellState.openSettings("widgets");
    }
}
