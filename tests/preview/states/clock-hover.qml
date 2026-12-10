import QtQuick
import Quickshell
import qs.core
import qs.services

// Resting on the bar's clock opens the clock menu (time, calendar,
// weather), not the notification center. It stays open while the pointer
// is over it; the bar's own "leave" when the menu covers it does not close
// it. Moving away closes it; a clicked-open menu ignores hover.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 4200

    function win() {
        return StubDesktop.windowByNamespace("sxmshell-calendar");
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

    property Timer opened: Timer {
        interval: 800
        running: true
        onTriggered: {
            if (!ShellState.calendarOpen)
                console.warn("hovering the clock did not open the clock menu");
            if (ShellState.notificationsOpen)
                console.warn("hovering the clock opened the notification center");
            root.win().hoverTracking = false;
            if (!root.find(root.win()?.contentItem, "clockHeader"))
                console.warn("no time header in the clock menu");
            // The menu now covers the bar: the clock reports a leave.
            ShellState.hoverTrigger("calendar", false);
        }
    }
    property Timer stays: Timer {
        interval: 1700
        running: true
        onTriggered: {
            if (!ShellState.calendarOpen)
                return console.warn("closed while the pointer had not moved");
            const w = root.win();
            const p = root.find(w.contentItem, "calendarPanel");
            // Off the clock and down into the menu.
            w.hoverAt(p.x + p.width / 2, 4);
            w.hoverAt(p.x + p.width / 2, p.y + p.height / 2);
        }
    }
    property Timer overPanel: Timer {
        interval: 2500
        running: true
        onTriggered: {
            if (!ShellState.calendarOpen)
                return console.warn("closed while hovering the menu");
            root.win().hoverAt(200, 900);
        }
    }
    property Timer away: Timer {
        interval: 3300
        running: true
        onTriggered: {
            if (ShellState.calendarOpen)
                console.warn("still open after the pointer moved away");
            // Opened with a click: hover does not close it.
            ShellState.toggleCalendar();
            root.win().hoverAt(200, 880);
            root.win().hoverAt(200, 900);
        }
    }
    property Timer clicked: Timer {
        interval: 4100
        running: true
        onTriggered: {
            root.checked = true;
            if (!ShellState.calendarOpen)
                console.warn("a clicked-open clock menu closed on hover");
        }
    }

    function run() {
        ShellState.hoverTrigger("calendar", true, "right");
    }
}
