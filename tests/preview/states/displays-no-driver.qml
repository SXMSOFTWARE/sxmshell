import QtQuick
import Quickshell
import qs.core
import qs.services

// After a kernel or driver update the card's driver may not load: the only
// screen is "Unknown-1" at 1024x768. Settings -> Displays says so and
// applies nothing, so the real screens' settings stay.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1100
    property int finishAt: 1300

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

    property Timer fallback: Timer {
        interval: 700
        running: true
        onTriggered: {
            const m = { name: "Unknown-1", description: "", mode: "1024x768@60.00", modes: ["1024x768@60.00"], x: 0, y: 0, scale: 1, transform: 0, disabled: false, vrr: false, width: 1024, height: 768, position: "" };
            Displays.applied = [m];
            Displays.monitors = [Object.assign({}, m, { scale: 2 })];
            const before = StubDesktop.started.length;
            Displays.apply();
            Displays.save();
            if (StubDesktop.started.length !== before || Displays.confirming)
                console.warn("applied without a driver:", JSON.stringify(StubDesktop.started.slice(before)));
        }
    }
    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const warn = w ? root.find(w.contentItem, "noDriverWarning") : null;
            if (!warn || !warn.visible)
                console.warn("no driver warning on the page");
        }
    }

    function run() {
        ShellState.settingsPage = "displays";
        ShellState.settingsOpen = true;
    }
}
