import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.integrations
import qs.services

// Alt+Tab: the windows, last used first, opening on the previous one;
// Alt+Tab again moves on; letting go of Alt (Hyprland's release key) goes
// there. Opening with Alt+Shift+Tab starts on the last one.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 2600

    function find(item, name, all) {
        const out = [];
        const walk = it => {
            if (!it)
                return;
            if (it.objectName === name)
                out.push(it);
            for (const c of it.children || [])
                walk(c);
        };
        walk(item);
        return all ? out : out[0] ?? null;
    }

    function run() {
        Compositor.luaConfig = false;
        ShellState.switcher(1);
    }

    property Timer opened: Timer {
        interval: 900
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-switcher");
            if (!w || !w.visible)
                return console.warn("switcher not shown");
            const tiles = root.find(w.contentItem, "switcherTile", true);
            if (tiles.length !== 5)
                console.warn("tiles:", tiles.length);
            if (w.index !== 1 || w.current.cls !== "kitty")
                console.warn("did not open on the previous window:", w.index, w.current?.cls);
            // Alt+Tab once more (the global shortcut while it is open).
            ShellState.switcher(1);
            if (w.current.cls !== "code")
                console.warn("second Tab:", w.current.cls);
        }
    }
    property Timer released: Timer {
        interval: 1800
        running: true
        onTriggered: {
            ShellState.switcherCommit();
            if (ShellState.switcherOpen)
                console.warn("still open after letting go of Alt");
            if (StubDesktop.dispatched.indexOf("focuswindow address:0x3") < 0)
                console.warn("focus not sent:", JSON.stringify(StubDesktop.dispatched));
            // Backwards: starts on the last window.
            ShellState.switcher(-1);
        }
    }
    property Timer back: Timer {
        interval: 2400
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-switcher");
            if (!w || w.current?.cls !== "discord")
                console.warn("Alt+Shift+Tab:", w?.current?.cls);
            ShellState.switcherOpen = false;
        }
    }
}
