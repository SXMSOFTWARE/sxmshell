pragma Singleton
import QtQuick
// Preview-only: collects layer-shell "windows" so Preview.qml can composite
// them onto a single fake desktop.
QtObject {
    property var env: ({})
    property string shellDir: ""
    // The real checkout (fixtures live in tests/, which the build copy omits).
    property string repoDir: ""
    // Output of scripts/widget-catalog.sh, run by the harness.
    property string widgetCatalog: ""
    // Third-party preview widgets that got to run (fixtures record it).
    property var ranWidgets: []
    property var fixedDate: null
    // Every execDetached command line, newest last (states check these).
    property var detached: []
    // Quickshell.reload() calls.
    property int reloads: 0
    // Every Hyprland.dispatch() argument, newest last.
    property var dispatched: []
    // Every IdleMonitor made (states set isIdle on them).
    property var idleMonitors: []
    // Every Process command line started, newest last.
    property var started: []
    // Make the session lock fail the way a compositor refuses it.
    property bool refuseLock: false
    // Make PAM start a conversation that never asks for anything.
    property bool pamHang: false
    property int screenWidth: 1920
    property int screenHeight: 1080
    property list<QtObject> windows
    // Set by the stub PolkitAgent; states call polkitAgent.request({...}).
    property var polkitAgent: null
    // Set by the stub NotificationServer; states call notify({...}).
    property var notificationServer: null
    property int _nextId: 100
    function notify(o) {
        const n = notificationServer._c.createObject(notificationServer, Object.assign({ id: _nextId++, server: notificationServer }, o));
        notificationServer.notification(n);
        return n;
    }
    function windowByNamespace(ns) {
        for (let i = 0; i < windows.length; i++)
            if (windows[i].namespace === ns)
                return windows[i];
        return null;
    }
    function register(w) {
        const l = [];
        for (let i = 0; i < windows.length; i++)
            l.push(windows[i]);
        l.push(w);
        windows = l;
    }
    function unregister(w) {
        const l = [];
        for (let i = 0; i < windows.length; i++)
            if (windows[i] !== w)
                l.push(windows[i]);
        windows = l;
    }
    // Sum of exclusive zones on an edge, excluding `self`.
    function zone(edge, self) {
        let z = 0;
        for (let i = 0; i < windows.length; i++) {
            const w = windows[i];
            if (w === self || !w.visible || w.exclusiveZone <= 0)
                continue;
            const a = w.anchors;
            const onEdge = edge === "top" ? (a.top && !a.bottom) : edge === "bottom" ? (a.bottom && !a.top) : edge === "left" ? (a.left && !a.right) : (a.right && !a.left);
            if (onEdge)
                z += w.exclusiveZone;
        }
        return z;
    }
}
