import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Right-click on a desktop widget: its menu (Customize, style, stacking,
// duplicate, lock screen, remove behind a confirm), and Customize opens
// the widget's settings beside it; a change shows on the widget at once.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2000
    property int finishAt: 2600
    property string clock: ""

    function run() {
    }

    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = find(c, name);
            if (f)
                return f;
        }
        return null;
    }
    function widgetWindow(id) {
        return StubDesktop.windows.find(w => w.namespace === "sxmshell-widget" && w.instance && w.instance.id === id);
    }

    property Timer add: Timer {
        interval: 600
        running: true
        onTriggered: {
            root.clock = Widgets.add("org.sxmshell.clock", "DP-1");
            Widgets.add("org.sxmshell.system", "DP-1");
        }
    }
    property Timer menu: Timer {
        interval: 900
        running: true
        onTriggered: {
            const w = root.widgetWindow(root.clock);
            if (!w)
                return console.warn("no clock window");
            w.showMenu(20, 20);
            if (!Menus.open)
                return console.warn("right click did not open the menu");
            const inst = Widgets.instances.find(i => i.id === root.clock);
            if (Menus.x !== inst.x + 20 || Menus.y !== inst.y + 20)
                console.warn("menu not at the pointer:", Menus.x, Menus.y);
            const items = Menus.level.items;
            const labels = items.filter(i => !i.separator).map(i => i.label);
            for (const l of ["Customize…", "Style", "Move and resize", "Bring to front", "Send to back", "Duplicate", "Also on the lock screen", "Remove"])
                if (labels.indexOf(l) < 0)
                    console.warn("menu misses", l);
            // Remove asks first: the item only opens a confirm.
            const rm = items.find(i => i.label === "Remove");
            if (!rm.children || rm.children.length !== 1 || rm.action)
                console.warn("remove is not behind a confirm");
            // Duplicate and stacking.
            items.find(i => i.label === "Duplicate").action();
            if (Widgets.instances.length !== 3)
                console.warn("duplicate did not add one:", Widgets.instances.length);
            items.find(i => i.label === "Send to back").action();
            if (Widgets.instances[0].id !== root.clock)
                console.warn("send to back did not reorder");
            items.find(i => i.label === "Also on the lock screen").action();
            if (Widgets.lockInstances.filter(i => i.widget === "org.sxmshell.clock").length !== 1)
                console.warn("not added to the lock screen");
            Menus.close();
            items.find(i => i.label === "Customize…").action();
        }
    }
    property Timer customize: Timer {
        interval: 1400
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-widget-customize");
            if (!w || !w.open)
                return console.warn("customize panel not open");
            const card = root.find(w.contentItem, "widgetCustomize");
            const inst = Widgets.instances.find(i => i.id === root.clock);
            if (!card)
                return console.warn("no customize card");
            // Beside the widget, not over it.
            if (card.x < inst.x + inst.width && card.x + card.width > inst.x)
                console.warn("panel covers the widget:", card.x, inst.x, inst.width);
            if (!root.find(card, "widgetForm"))
                console.warn("no settings form in the panel");
            Widgets.setStyle(root.clock, "glass", 0.5);
            const ww = root.widgetWindow(root.clock);
            const wc = root.find(ww.contentItem, "widgetCard");
            if (Widgets.styleOf(Widgets.instances.find(i => i.id === root.clock)).style !== "glass" || !wc)
                console.warn("style change not applied");
        }
    }
    property Timer done: Timer {
        interval: 2300
        running: true
        onTriggered: {
            Widgets.remove(root.clock);
            if (Widgets.customizing !== "")
                console.warn("panel kept for a removed widget");
            root.checked = true;
        }
    }
}
