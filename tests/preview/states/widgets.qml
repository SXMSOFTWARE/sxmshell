import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// SxMwidgets: built-in widgets go on the desktop right away; a third-party
// widget gets a window but its code only runs once approved; a broken
// manifest is listed with its errors and cannot be added.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 2300

    function windows(ns) {
        return StubDesktop.windows.filter(w => w.namespace === ns && w.visible);
    }

    property Timer add: Timer {
        interval: 600
        running: true
        onTriggered: {
            const ids = Widgets.catalog.map(c => c.id).sort();
            if (JSON.stringify(ids) !== JSON.stringify(["org.example.broken", "org.example.hello", "org.sxmshell.battery", "org.sxmshell.calendar", "org.sxmshell.cat", "org.sxmshell.clock", "org.sxmshell.media", "org.sxmshell.notes", "org.sxmshell.system", "org.sxmshell.visualizer", "org.sxmshell.weather"]))
                console.warn("catalog:", JSON.stringify(ids));
            const broken = Widgets.entry("org.example.broken");
            if (!broken || broken.errors.length === 0)
                console.warn("broken manifest has no errors");
            if (Widgets.add("org.example.broken", "DP-1") !== "")
                console.warn("a broken widget was added");
            Widgets.add("org.sxmshell.clock", "DP-1");
            Widgets.add("org.sxmshell.system", "DP-1");
            Widgets.add("org.sxmshell.media", "DP-1");
            Widgets.add("org.example.hello", "DP-1");
        }
    }
    property Timer before: Timer {
        interval: 1000
        running: true
        onTriggered: {
            if (root.windows("sxmshell-widget").length !== 4)
                console.warn("widget windows:", root.windows("sxmshell-widget").length);
            if (StubDesktop.ranWidgets.length !== 0)
                console.warn("third-party widget ran before approval");
            const sys = Config.widgets.instances.find(i => i.widget === "org.sxmshell.system");
            Widgets.place(sys.id, { x: 1201, y: 61, width: 280, height: 136 }, 1920, 1080);
        }
    }
    property Timer approve: Timer {
        interval: 1700
        running: true
        onTriggered: {
            Widgets.approve("org.example.hello");
        }
    }
    property Timer after: Timer {
        interval: 2100
        running: true
        onTriggered: {
            root.checked = true;
            if (JSON.stringify(StubDesktop.ranWidgets) !== '["org.example.hello"]')
                console.warn("after approval:", JSON.stringify(StubDesktop.ranWidgets));
            const sys = Config.widgets.instances.find(i => i.widget === "org.sxmshell.system");
            if (sys.x !== 1200 || sys.y !== 64 || sys.width !== 280)
                console.warn("placed:", JSON.stringify(sys));
            Widgets.remove(sys.id);
            if (Config.widgets.instances.some(i => i.id === sys.id))
                console.warn("remove did nothing");
        }
    }

    function run() {
        Notifications.clearAll();
    }
}
