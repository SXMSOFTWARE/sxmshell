pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.config
import qs.core
import "../core/NotifyGroups.js" as NG
import "../core/NotifyRules.js" as NR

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
    // history by app, newest group first (control center).
    readonly property var groups: NG.group(history)
    // group key -> true when expanded
    property var expanded: ({})
    property list<QtObject> popups: []
    // Arrived since the control center was last opened (the cat's "+N").
    property int unread: 0
    // Apps with a rule, then apps in the history (Settings -> Notifications).
    readonly property var ruleApps: NR.apps(Config.notifications.rules, Config.notifications.mutedApps, history.map(n => n.appName))
    // Every notification that is not from a silent or hidden app, DND or not.
    signal arrived(var notification, bool critical)
    // notification id -> receive time (ms)
    property var times: ({})

    function toggleDnd() {
        Config.notifications.dnd = !Config.notifications.dnd;
    }

    // normal | silent | important | hide (core/NotifyRules.js)
    function ruleFor(appName) {
        return NR.ruleFor(Config.notifications.rules, Config.notifications.mutedApps, appName);
    }

    function setRule(appName, rule) {
        // The rule replaces the older muted list for this app.
        Config.notifications.mutedApps = Config.notifications.mutedApps.filter(a => a !== appName);
        Config.notifications.rules = NR.withRule(Config.notifications.rules, appName, rule);
    }

    function isMuted(appName) {
        const r = ruleFor(appName);
        return r === "silent" || r === "hide";
    }

    function toggleMuted(appName) {
        setRule(appName, isMuted(appName) ? "normal" : "silent");
    }

    function isExpanded(key) {
        return expanded[key] === true;
    }

    function toggleGroup(key) {
        const e = Object.assign({}, expanded);
        e[key] = !e[key];
        expanded = e;
    }

    function dismissGroup(g) {
        for (const n of g.items.slice())
            dismiss(n);
    }

    // Inline reply (the "inline-reply" capability, e.g. chat apps).
    function reply(n, text) {
        if (!n || !n.hasInlineReply || text.trim() === "")
            return;
        n.sendInlineReply(text);
        hidePopup(n);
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

    Connections {
        target: ShellState
        function onControlCenterOpenChanged() {
            if (ShellState.controlCenterOpen)
                root.unread = 0;
        }
        function onNotificationsOpenChanged() {
            if (ShellState.notificationsOpen)
                root.unread = 0;
        }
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
        inlineReplySupported: true

        onNotification: n => {
            const critical = n.urgency === NotificationUrgency.Critical;
            const act = NR.decide(root.ruleFor(n.appName), critical, root.dnd);
            if (!act.keep) {
                // "Hide": never listed, closed at once.
                n.dismiss();
                return;
            }
            n.tracked = true;
            root.times[n.id] = Date.now();

            const tracked = server.trackedNotifications.values;
            const overflow = tracked.length - Math.max(1, Config.notifications.maxHistory);
            for (let i = 0; i < overflow; i++)
                tracked[i].dismiss();

            if (!act.unread)
                return;
            root.unread++;
            root.arrived(n, critical);
            if (!act.popup)
                return;
            const next = [n].concat(root.popups.filter(p => p.id !== n.id));
            root.popups = next.slice(0, Math.max(1, Config.notifications.maxPopups));
            n.closed.connect(() => root.hidePopup(n));
        }
    }
}
