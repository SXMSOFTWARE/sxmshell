import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Right-click on the desktop: the shell's own menu, not the compositor's.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1100

    property Timer check: Timer {
        interval: 700
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-menu");
            if (!w || !w.visible)
                return console.warn("menu not open");
            if (w.rows.length !== 9)
                console.warn("rows:", w.rows.length);
            if (!Menus.open)
                console.warn("Menus not open");
        }
    }
    property Timer pick: Timer {
        interval: 1000
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-menu");
            w.activate(w.rows[4]);
            if (Menus.open)
                console.warn("menu stayed open after a pick");
            if (!ShellState.settingsOpen || ShellState.settingsPage !== "displays")
                console.warn("displays settings not opened:", ShellState.settingsPage);
            ShellState.closeAll();
        }
    }

    function run() {
        Config.wallpaper.backend = "shell";
        DesktopMenu.open(Quickshell.screens[0], 420, 300);
    }
}
