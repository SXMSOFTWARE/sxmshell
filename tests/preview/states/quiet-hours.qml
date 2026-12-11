import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Quiet hours, 22:00 to 07:00: Silent turns on at the start; turning it
// off by hand in the night is left alone; it goes off at the end. Silent
// that was on before the start stays on after the end. Settings ->
// Notifications shows the times.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2600
    property int finishAt: 3200

    function at(h, m) {
        StubDesktop.fixedDate = new Date(2026, 11, 11, h, m, 0);
    }
    function expect(dnd, when) {
        if (Config.notifications.dnd !== dnd)
            console.warn("silent at", when, "is", Config.notifications.dnd, "inside:", QuietHours.inside);
    }
    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = root.find(c, name);
            if (f)
                return f;
        }
        return null;
    }

    function run() {
        root.at(21, 58);
        Config.notifications.dnd = false;
        Config.notifications.quietHours.from = "22:00";
        Config.notifications.quietHours.to = "07:00";
        Config.notifications.quietHours.enabled = true;
    }

    property Timer night: Timer {
        interval: 500
        running: true
        onTriggered: {
            root.expect(false, "21:58");
            root.at(22, 0);
            root.expect(true, "22:00");
            Config.notifications.dnd = false;   // by hand
            root.at(23, 30);
            root.expect(false, "23:30 after turning it off");
            Config.notifications.dnd = true;    // by hand again
            root.at(7, 0);
            root.expect(false, "07:00");
            // Already silent before the window: stays silent after.
            root.at(21, 0);
            Config.notifications.dnd = true;
            root.at(22, 1);
            root.at(7, 1);
            root.expect(true, "07:01, silent from before");
            Config.notifications.dnd = false;
            // Off: nothing happens at 22:00.
            Config.notifications.quietHours.enabled = false;
            root.at(22, 5);
            root.expect(false, "22:05 with quiet hours off");
            Config.notifications.quietHours.enabled = true;
            root.expect(true, "turned on inside the window");
            ShellState.openSettings("notifications");
        }
    }
    property Timer page: Timer {
        interval: 2200
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const row = w ? root.find(w.contentItem, "quietHoursRow") : null;
            const from = w ? root.find(w.contentItem, "quietHoursFrom") : null;
            if (!row || !from)
                console.warn("no quiet hours in Settings -> Notifications");
            else if (row.description !== "On now, until 07:00" || from.text !== "22:00")
                console.warn("row:", row.description, from.text);
            root.checked = true;
        }
    }
}
