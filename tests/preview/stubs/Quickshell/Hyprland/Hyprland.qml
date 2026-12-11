pragma Singleton
import QtQuick
import Quickshell
QtObject {
    id: root
    property var mon: ({ name: "DP-1", activeWorkspace: { id: 2 } })
    property QtObject workspaces: QtObject {
        property var values: [1, 2, 3, 5].map(i => ({ id: i, name: String(i), monitor: root.mon }))
    }
    property var focusedMonitor: mon
    // Windows by address (Quickshell gives them without "0x"); `wayland`
    // is what a ScreencopyView captures.
    property QtObject toplevels: QtObject {
        property var values: ["1", "2", "3", "4", "5"].map(a => ({ address: a, wayland: { address: a } }))
    }
    // Hyprland's event stream (name, data); states emit it.
    signal rawEvent(var event)
    function monitorFor(screen) { return mon; }
    function dispatch(cmd) {
        console.log("[stub] hyprland dispatch", cmd);
        StubDesktop.dispatched = StubDesktop.dispatched.concat([cmd]);
    }
}
