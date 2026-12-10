import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Arrange mode's side panel: "Add widget" opens it (not Settings); it lists
// the built-ins under "SxMshell Defaults" and an import field; dragging a
// tile onto the desktop puts the widget where it was dropped, a drop on the
// panel itself adds nothing.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 1700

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

    property Timer open: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-widgets-edit");
            if (!w)
                return console.warn("no edit layer");
            w.toggleDrawer();
            if (ShellState.settingsOpen)
                console.warn("Add widget opened Settings");
            if (!w.drawerOpen)
                console.warn("drawer not open");
        }
    }
    property Timer check: Timer {
        interval: 1100
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-widgets-edit");
            const c = w.contentItem;
            if (!root.find(c, "widgetDrawer")?.visible)
                console.warn("drawer not shown");
            if (!root.find(c, "drawerGroup-defaults"))
                console.warn("no SxMshell Defaults group");
            for (const id of ["org.sxmshell.clock", "org.sxmshell.weather", "org.sxmshell.notes"])
                if (!root.find(c, "drawerTile-" + id))
                    console.warn("no tile for", id);
            if (!root.find(c, "drawerSource"))
                console.warn("no import field in the drawer");

            w.dropWidget("org.sxmshell.clock", 400, 300);
            const placed = Widgets.instances.filter(i => i.widget === "org.sxmshell.clock");
            if (placed.length !== 1)
                return console.warn("dropped widget not added:", placed.length);
            if (Math.abs(placed[0].x - 400) > 8 || Math.abs(placed[0].y - 300) > 8)
                console.warn("not placed at the drop:", placed[0].x, placed[0].y);

            const n = Widgets.instances.length;
            w.dropWidget("org.sxmshell.system", w.width - 40, 300);
            if (Widgets.instances.length !== n)
                console.warn("a drop on the panel added a widget");
        }
    }

    function run() {
        Notifications.clearAll();
        Widgets.editing = true;
    }
}
