import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// More built-in widgets in their card styles: a glass visualizer fed by
// cava (started only while one is on screen), a bare calendar, a notes
// card that keeps what is typed, and the battery ring.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1600
    property int finishAt: 2600
    property string viz: ""
    property string notes: ""
    property int before: 0

    function windowOf(id) {
        return StubDesktop.windows.find(w => w.namespace === "sxmshell-widget" && w.visible && w.instance && w.instance.id === id) ?? null;
    }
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

    property Timer add: Timer {
        interval: 600
        running: true
        onTriggered: {
            // The bar and island visualizers are off here (run()).
            if (Cava.users !== 0)
                console.warn("cava held with no visualizer on screen:", Cava.users);
            root.before = StubDesktop.started.length;
            root.viz = Widgets.add("org.sxmshell.visualizer", "DP-1");
            Widgets.setStyle(root.viz, "glass", 1);
            Widgets.setSetting(root.viz, "look", "mirror");
            Widgets.setSetting(root.viz, "accent", true);
            const cal = Widgets.add("org.sxmshell.calendar", "DP-1");
            Widgets.setStyle(cal, "bare", 1);
            root.notes = Widgets.add("org.sxmshell.notes", "DP-1");
            Widgets.setStyle(root.notes, "card", 0.7);
            Widgets.add("org.sxmshell.battery", "DP-1");
        }
    }
    property Timer look: Timer {
        interval: 1100
        running: true
        onTriggered: {
            if (!StubDesktop.started.slice(root.before).some(c => c.indexOf("exec cava") >= 0))
                console.warn("visualizer did not start cava");
            if (Cava.silent)
                console.warn("no levels from cava");
            // Style and setting changes keep the window: one hold, not one
            // per rebuild.
            if (Cava.users !== 1)
                console.warn("cava holders:", Cava.users);
            const g = root.find(root.windowOf(root.viz)?.contentItem, "widgetCard");
            if (!g)
                return console.warn("no card in the visualizer window");
            if (Math.abs(g.color.a - 0.42) > 0.01 || g.highlight !== 0.16)
                console.warn("glass card:", g.color.a, g.highlight);
            const n = root.find(root.windowOf(root.notes)?.contentItem, "widgetCard");
            if (Math.abs(n.color.a - 0.6) > 0.01)
                console.warn("card at 0.7:", n.color.a);
            // Typing in the note saves it with the instance.
            const ed = root.find(root.windowOf(root.notes)?.contentItem, "noteEdit");
            if (!ed)
                return console.warn("no note editor");
            ed.forceActiveFocus();
            ed.text = "pick up bread\ncall Deniz";
        }
    }
    property Timer gone: Timer {
        interval: 2000
        running: true
        onTriggered: {
            Widgets.remove(root.viz);
        }
    }
    property Timer after: Timer {
        interval: 2400
        running: true
        onTriggered: {
            root.checked = true;
            if (Cava.users !== 0)
                console.warn("cava still held after the visualizer left:", Cava.users);
            const ni = Config.widgets.instances.find(i => i.id === root.notes);
            if (ni.settings.text !== "pick up bread\ncall Deniz")
                console.warn("note not saved:", JSON.stringify(ni.settings));
            const s = Widgets.styleOf(ni);
            if (s.style !== "card" || s.opacity !== 0.7)
                console.warn("notes style:", JSON.stringify(s));
        }
    }

    function run() {
        Config.bar.visualizer = "off";
        Config.bar.islandVisualizer = false;
    }
}
