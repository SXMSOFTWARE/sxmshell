pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.config

// freedesktop notification daemon (org.freedesktop.Notifications).
// Make sure no other daemon (mako, dunst, swaync) is running.
//
// history: every tracked notification, newest first (capped at maxHistory).
// popups:  the ones currently shown on screen.
Singleton {
    id: root

    readonly property bool dnd: Config.notifications.dnd
    readonly property var history: server.trackedNotifications.values.slice().reverse()
    readonly property int count: server.trackedNotifications.values.length
    property list<QtObject> popups: []
    // notification id -> receive time (ms)
    property var times: ({})

    function toggleDnd() {
        Config.notifications.dnd = !Config.notifications.dnd;
    }

    function isMuted(appName) {
        return Config.notifications.mutedApps.indexOf(appName) >= 0;
    }

    function toggleMuted(appName) {
        const list = Config.notifications.mutedApps.slice();
        const i = list.indexOf(appName);
        if (i >= 0)
            list.splice(i, 1);
        else
            list.push(appName);
        Config.notifications.mutedApps = list;
    }

    function hidePopup(n) {
        popups = popups.filter(p => p !== n);
    }

    function dismiss(n) {
        hidePopup(n);
        n.dismiss();
    }

    function clearAll() {
        popups = [];
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
    }

    function timeOf(n) {
        return times[n.id] ?? Date.now();
    }

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyImagesSupported: false
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            root.times[n.id] = Date.now();

            const tracked = server.trackedNotifications.values;
            const overflow = tracked.length - Math.max(1, Config.notifications.maxHistory);
            for (let i = 0; i < overflow; i++)
                tracked[i].dismiss();

            const critical = n.urgency === NotificationUrgency.Critical;
            if ((root.dnd && !critical) || root.isMuted(n.appName))
                return;
            const next = [n].concat(root.popups.filter(p => p.id !== n.id));
            root.popups = next.slice(0, Math.max(1, Config.notifications.maxPopups));
            n.closed.connect(() => root.hidePopup(n));
        }
    }
}
