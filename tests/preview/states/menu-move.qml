import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// The right-click menu: a right click elsewhere while it is open moves it
// there; a left click outside closes it at once with a short fade, and the
// window is gone right after (no lingering, then a sudden vanish).
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1800
    property real closedAt: 0

    function win() {
        return StubDesktop.windowByNamespace("sxmshell-menu");
    }

    property Timer move: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = root.win();
            if (!w || !w.open)
                return console.warn("menu not open");
            Menus.push({ items: [{ label: "x" }] });
            w.outsidePress(Qt.RightButton, 1100, 600);
            if (!Menus.open)
                console.warn("right click outside closed the menu");
            if (Menus.x !== 1100 || Menus.y !== 600)
                console.warn("menu not moved:", Menus.x, Menus.y);
            if (Menus.stack.length !== 1)
                console.warn("submenu kept after moving:", Menus.stack.length);
            // It comes in at the new place with the open animation, not
            // all at once.
            const card = root.find(w.contentItem, "menuCard");
            if (!card)
                return console.warn("no menu card");
            if (card.opacity > 0.5)
                console.warn("moved menu shown at once, opacity", card.opacity);
            root.cardAfter.start();
        }
    }
    property Timer cardAfter: Timer {
        interval: 220
        onTriggered: {
            const card = root.find(root.win().contentItem, "menuCard");
            if (card.opacity < 0.99)
                console.warn("moved menu not fully shown:", card.opacity);
        }
    }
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
    property Timer close: Timer {
        interval: 1100
        running: true
        onTriggered: {
            const w = root.win();
            w.outsidePress(Qt.LeftButton, 200, 200);
            if (Menus.open)
                console.warn("left click outside did not close");
            if (w.hideAfter > 200)
                console.warn("window lingers for", w.hideAfter, "ms");
            root.gone.start();
        }
    }
    property Timer gone: Timer {
        interval: 300
        onTriggered: {
            root.checked = true;
            if (root.win().visible)
                console.warn("menu window still mapped 300 ms after closing");
        }
    }

    function run() {
        Config.wallpaper.backend = "shell";
        DesktopMenu.open(Quickshell.screens[0], 420, 300);
    }
}
