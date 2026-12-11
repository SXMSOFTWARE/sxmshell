import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Notification center. Resting the pointer on the clock / idle island opens
// it without a click and leaving closes it; the bar's bell opens it and
// keeps it open; the switch turns on do not disturb.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2900
    property int finishAt: 3000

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
    // The popups share the namespace; the center is the one with hoverAt
    // (built when it first opens).
    function win() {
        const l = StubDesktop.windows;
        for (let i = 0; i < l.length; i++)
            if (l[i].namespace === "sxmshell-notifications" && typeof l[i].hoverAt === "function")
                return l[i];
        return null;
    }

    property Timer fill: Timer {
        interval: 400
        running: true
        onTriggered: {
            Notifications.clearAll();
            StubDesktop.notify({ appName: "Discord", appIcon: "discord", summary: "Mert", body: "akşam lan party var mı" });
            StubDesktop.notify({ appName: "Discord", appIcon: "discord", summary: "Ece", body: "yeni ekran görüntüsü aracı geldi" });
            StubDesktop.notify({ appName: "Spotify", appIcon: "spotify", summary: "Now playing", body: "Daft Punk — Veridis Quo" });
            ShellState.hoverNotifications(true, "center");
        }
    }
    property Timer hovered: Timer {
        interval: 900
        running: true
        onTriggered: {
            if (!ShellState.notificationsOpen || !ShellState.notificationsByHover)
                console.warn("hover did not open it");
            const w = root.win();
            if (!w || !w.visible)
                console.warn("window not shown");
            // The island reports a leave as the panel covers it: that alone
            // does not close it; the pointer moving away does.
            ShellState.hoverNotifications(false);
            w.hoverTracking = false;
            w.hoverAt(960, 20);
            w.hoverAt(200, 900);
        }
    }
    property Timer left: Timer {
        interval: 1600
        running: true
        onTriggered: {
            if (ShellState.notificationsOpen)
                console.warn("still open after the pointer left");
            const bar = StubDesktop.windowByNamespace("sxmshell-bar");
            const bell = root.find(bar ? bar.contentItem : null, "notificationsButton");
            if (!bell)
                return console.warn("no bell in the bar");
            bell.clicked({ button: Qt.LeftButton });
            if (!ShellState.notificationsOpen || ShellState.notificationsByHover || ShellState.notificationsSide !== "right")
                console.warn("bell:", ShellState.notificationsOpen, ShellState.notificationsByHover, ShellState.notificationsSide);
            root.win().hoverAt(210, 900);
        }
    }
    property Timer pinned: Timer {
        interval: 2300
        running: true
        onTriggered: {
            root.checked = true;
            if (!ShellState.notificationsOpen)
                console.warn("bell-opened center closed on leave");
            // An icon button, not a switch.
            const b = root.find(root.win().contentItem, "dndButton");
            if (!b)
                return console.warn("no dnd button");
            if (b.icon !== "notifications")
                console.warn("dnd off shows:", b.icon);
            b.clicked(null);
            if (!Notifications.dnd || b.icon !== "notifications_off" || !b.toggled)
                console.warn("dnd on:", Notifications.dnd, b.icon, b.toggled);
            b.clicked(null);
        }
    }

    function run() {
    }
}
