import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.integrations
import qs.services

// Settings -> Displays with a Lua config: the external screen becomes the
// primary one (moves to 0x0), is dragged to the laptop's left and snaps
// there; Apply writes sxmshell-monitors.lua and reloads, Keep remembers the
// primary screen.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1000
    property int finishAt: 2000

    function pos(name) {
        const m = Displays.monitors.find(x => x.name === name);
        return m ? m.x + "x" + m.y : "?";
    }

    property Timer arrange: Timer {
        interval: 700
        running: true
        onTriggered: {
            if (!Displays.loaded)
                return console.warn("not loaded");
            Compositor.luaConfig = true;
            Displays.setPrimary("HDMI-A-1");
            if (root.pos("HDMI-A-1") !== "0x0" || root.pos("eDP-1") !== "-1920x0")
                console.warn("primary not at 0x0:", root.pos("HDMI-A-1"), root.pos("eDP-1"));
            // Dropped left of the laptop, a little low.
            Displays.moveTo("HDMI-A-1", -2900, 80);
            if (root.pos("HDMI-A-1") !== "0x0" || root.pos("eDP-1") !== "1920x0")
                console.warn("drag did not snap:", root.pos("HDMI-A-1"), root.pos("eDP-1"));
            Displays.apply();
            const w = StubDesktop.started.filter(c => c.indexOf("sxmshell-monitors.lua") >= 0);
            // On trial: the file before it is kept as .revert.
            if (w.length !== 1 || w[0].indexOf('output = "eDP-1", mode = "2880x1800@120.00", position = "1920x0"') < 0 || w[0].indexOf('monitor = "HDMI-A-1", default = true') < 0 || w[0].indexOf("hyprctl reload") < 0 || w[0].indexOf("$f.revert") < 0 || !/ trial$/.test(w[0]))
                console.warn("lua apply:", JSON.stringify(w));
            if (StubDesktop.started.some(c => c.indexOf("hyprctl keyword monitor") >= 0))
                console.warn("keyword sent to a Lua config");
            Displays.keep();
            if (!StubDesktop.started.some(c => c === "rm -f " + Displays.luaFile + ".revert"))
                console.warn("kept, but the file before it was not dropped");
            if (Config.displays.primary !== "HDMI-A-1")
                console.warn("primary not remembered:", Config.displays.primary);
            if (Compositor.primaryScreen && Compositor.primaryScreen.name !== "HDMI-A-1" && Quickshell.screens.some(s => s.name === "HDMI-A-1"))
                console.warn("primaryScreen:", Compositor.primaryScreen.name);
        }
    }
    property Timer done: Timer {
        interval: 1500
        running: true
        onTriggered: root.checked = true
    }

    function run() {
        ShellState.openSettings("displays");
    }
}
