import QtQuick
import Quickshell
import qs.core
import qs.services

// Launcher's newer prefixes: "=10 km mi" converts units, "@kitty" lists
// open windows, "#ses" finds a Settings page and opens it. Ends on the
// window list.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 2000

    function launcher() {
        return StubDesktop.windowByNamespace("sxmshell-launcher");
    }
    function reopen(q) {
        if (!ShellState.launcherOpen)
            ShellState.toggleLauncher();
        launcher().query = q;
    }

    property Timer units: Timer {
        interval: 300
        running: true
        onTriggered: {
            root.reopen("=10 km mi");
            const m = root.launcher().modes;
            if (m.count !== 1 || !m.unit)
                return console.warn("unit result:", m.count, JSON.stringify(m.unit));
            root.launcher().launchCurrent();
            if (Quickshell.clipboardText !== "6.21371 mi")
                console.warn("unit copied:", Quickshell.clipboardText);
        }
    }
    property Timer settings: Timer {
        interval: 600
        running: true
        onTriggered: {
            root.reopen("#notif");
            const m = root.launcher().modes;
            if (m.count !== 1 || m.rows[0].ref !== "notifications")
                return console.warn("settings rows:", JSON.stringify(m.rows.map(r => r.ref)));
            root.launcher().launchCurrent();
            if (!ShellState.settingsOpen || ShellState.settingsPage !== "notifications")
                console.warn("settings page:", ShellState.settingsOpen, ShellState.settingsPage);
            ShellState.settingsOpen = false;
        }
    }
    property Timer windows: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            root.reopen("@kitty");
            const m = root.launcher().modes;
            if (m.count !== 2)
                console.warn("window rows:", JSON.stringify(m.rows.map(r => r.title)));
        }
    }

    function run() {
    }
}
