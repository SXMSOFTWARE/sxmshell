import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Per-app notification rules in silent mode: Discord is hidden (never
// listed), Signal is silent (listed, no popup, no unread), Slack is
// important (pops up although silent mode is on). Ends on Settings ->
// Notifications -> Apps.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 1900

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

    property Timer send: Timer {
        interval: 300
        running: StubDesktop.notificationServer && StubDesktop.notificationServer.seeded
        onTriggered: {
            Config.notifications.dnd = true;
            Notifications.setRule("Discord", "hide");
            Notifications.setRule("Signal", "silent");
            Notifications.setRule("Slack", "important");
            const before = Notifications.unread;
            const hid = StubDesktop.notify({ appName: "Discord", appIcon: "discord", summary: "Mert", body: "akşam lan party var mı" });
            const sig = StubDesktop.notify({ appName: "Signal", appIcon: "signal", summary: "Annem", body: "Yemek hazır." });
            const slack = StubDesktop.notify({ appName: "Slack", appIcon: "slack", summary: "Deploy", body: "Yayın 10 dakika sonra." });
            if (Notifications.history.indexOf(hid) >= 0 || Notifications.popups.indexOf(hid) >= 0)
                console.warn("hidden app was listed");
            if (!Notifications.history.some(n => n === sig))
                console.warn("silent app not listed");
            if (Notifications.popups.indexOf(sig) >= 0)
                console.warn("silent app popped up");
            if (Notifications.popups.indexOf(slack) < 0)
                console.warn("important app did not pop up in silent mode");
            if (Notifications.unread !== before + 1)
                console.warn("unread:", Notifications.unread - before);
            Notifications.setRule("Slack", "normal");
            if (Config.notifications.rules.Slack !== undefined)
                console.warn("normal kept a rule:", JSON.stringify(Config.notifications.rules));
            Notifications.setRule("Slack", "important");
        }
    }
    property Timer open: Timer {
        interval: 800
        running: true
        onTriggered: ShellState.openSettings("notifications")
    }
    property Timer scroll: Timer {
        interval: 1150
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const apps = w ? root.find(w.contentItem, "notifyApps") : null;
            if (!apps)
                return console.warn("no Apps section");
            if (!root.find(apps, "notifyApp:Slack"))
                console.warn("no row for Slack");
            let f = apps.parent;
            while (f && f.contentY === undefined)
                f = f.parent;
            if (f)
                f.contentY = Math.max(0, f.contentHeight - f.height);
        }
    }

    function run() {
    }
}
