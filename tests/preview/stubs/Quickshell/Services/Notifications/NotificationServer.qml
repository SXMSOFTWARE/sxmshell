import QtQuick
import Quickshell
QtObject {
    id: root
    property bool keepOnReload
    property bool persistenceSupported
    property bool bodySupported
    property bool bodyMarkupSupported
    property bool bodyImagesSupported
    property bool actionsSupported
    property bool imageSupported
    property bool inlineReplySupported
    property QtObject trackedNotifications: QtObject {
        property var values: []
    }
    signal notification(var n)

    function _track(n) { trackedNotifications.values = trackedNotifications.values.concat([n]); }
    function _untrack(n) { trackedNotifications.values = trackedNotifications.values.filter(x => x !== n); }

    property Component _c: Component { StubNotification {} }
    property var _seed: [
        { appName: "Discord", appIcon: "discord", summary: "Ece", body: "Yeni shell çok güzel olmuş! 🔥" },
        { appName: "Spotify", appIcon: "spotify", summary: "Now playing", body: "Midnight City — M83" },
        { appName: "System", appIcon: "", summary: "Updates available", body: "12 packages can be upgraded with <b>pacman -Syu</b>", actions: [{ identifier: "update", text: "Update now", invoke: function () {} }, { identifier: "later", text: "Later", invoke: function () {} }] }
    ]
    // True once the sample notifications have been sent (states start after).
    property bool seeded: false
    Component.onCompleted: StubDesktop.notificationServer = root
    property Timer _t: Timer {
        interval: 50
        running: true
        onTriggered: {
            let id = 1;
            for (const s of root._seed) {
                const n = root._c.createObject(root, Object.assign({ id: id++, server: root }, s));
                root.notification(n);
            }
            root.seeded = true;
        }
    }
}
