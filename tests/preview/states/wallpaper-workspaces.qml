import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import qs.core
import qs.services

// A picture per workspace: with wallpaper.perWorkspace on, the picker can
// set a picture for the workspace on screen; switching workspaces swaps
// the screen's picture (only that screen), back to the shared one where a
// workspace has none. Turned off, switches change nothing.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 2400
    property int before: 0

    function picker() {
        return StubDesktop.windowByNamespace("sxmshell-wallpaper");
    }
    function runs() {
        return StubDesktop.started.slice(root.before).filter(c => /\/wallpaper\.sh /.test(c));
    }
    function goTo(ws) {
        root.before = StubDesktop.started.length;
        Hyprland.mon = { name: "DP-1", activeWorkspace: { id: ws } };
        Hyprland.focusedMonitor = Hyprland.mon;
    }

    property Timer pick: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = root.picker();
            if (!w || w.forWorkspace === undefined)
                return console.warn("no workspace choice in the picker");
            w.forWorkspace = true;
            root.before = StubDesktop.started.length;
            const fern = w.grid.model.findIndex(p => p.endsWith("/fern.jpg"));
            w.setAt(fern);
        }
    }
    property Timer picked: Timer {
        interval: 1000
        running: true
        onTriggered: {
            const map = Config.wallpaper.workspaces ?? {};
            if (!(map["2"] ?? "").endsWith("/fern.jpg"))
                console.warn("workspace 2 picture:", JSON.stringify(map));
            const r = root.runs();
            if (r.length !== 1 || !/fern\.jpg \S+ \S+ DP-1$/.test(r[0]))
                console.warn("set on the screen only:", JSON.stringify(r));
            if (Wallpaper.current.endsWith("/fern.jpg"))
                console.warn("the shared wallpaper changed");
            root.goTo(3);
        }
    }
    property Timer other: Timer {
        interval: 1400
        running: true
        onTriggered: {
            const r = root.runs();
            if (r.length !== 1 || r[0].indexOf(Wallpaper.current + " ") < 0 || !r[0].endsWith(" DP-1"))
                console.warn("workspace 3 should show the shared one:", JSON.stringify(r), Wallpaper.current);
            root.goTo(2);
        }
    }
    property Timer back: Timer {
        interval: 1800
        running: true
        onTriggered: {
            const r = root.runs();
            if (r.length !== 1 || !/fern\.jpg \S+ \S+ DP-1$/.test(r[0]))
                console.warn("back on 2:", JSON.stringify(r));
            // Turning it off puts the shared one back on screen at once.
            root.before = StubDesktop.started.length;
            Config.wallpaper.perWorkspace = false;
            const r2 = root.runs();
            if (r2.length !== 1 || r2[0].indexOf(Wallpaper.current + " ") < 0)
                console.warn("off: shared not restored:", JSON.stringify(r2));
            root.goTo(3);
        }
    }
    property Timer off: Timer {
        interval: 2200
        running: true
        onTriggered: {
            root.checked = true;
            if (root.runs().length !== 0)
                console.warn("switched while off:", JSON.stringify(root.runs()));
            Wallpaper.clearWorkspace("2");
            if ((Config.wallpaper.workspaces ?? {})["2"] !== undefined)
                console.warn("not cleared");
        }
    }

    function run() {
        // These cover the swww/awww backend; the shell-drawn one has its own state.
        Config.wallpaper.backend = "swww";
        Config.wallpaper.perWorkspace = true;
        Config.wallpaper.workspaces = {};
        ShellState.toggleWallpaper();
    }
}
