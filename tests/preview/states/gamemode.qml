import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.services

// Automatic game mode looks for a game only when a window opens or closes,
// never on a clock: one scan at start, none while nothing happens, then a
// game window turns game mode on and closing it turns it off again.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 5700
    property int finishAt: 6400

    function scans() {
        return StubDesktop.started.filter(c => c.indexOf("pgrep -x gamescope") >= 0).length;
    }
    function game(running) {
        StubProcesses.outputs = [{ match: "pgrep -x gamescope", code: running ? 0 : 1, out: "" }].concat(StubProcesses.outputs);
    }

    // Quiet desktop: the start scan only, and no game.
    property Timer quiet: Timer {
        interval: 1200
        running: true
        onTriggered: {
            if (root.scans() !== 1)
                console.warn("scans with nothing happening:", root.scans());
            if (GameMode.active)
                console.warn("game mode on with no game");
            root.game(true);
            Hyprland.rawEvent({ name: "openwindow", data: "5a1,2,steam_app_1091500,Cyberpunk 2077" });
        }
    }
    property Timer started: Timer {
        interval: 3000
        running: true
        onTriggered: {
            if (!GameMode.active)
                console.warn("a game window did not start game mode");
            root.game(false);
            Hyprland.rawEvent({ name: "closewindow", data: "5a1" });
        }
    }
    // The scan after a window closes waits 1.5 s; a slow machine (CI) can
    // take a while longer, so look well after that.
    property Timer ended: Timer {
        interval: 5600
        running: true
        onTriggered: {
            root.checked = true;
            if (GameMode.active)
                console.warn("game mode stayed on after the game closed");
            if (root.scans() !== 3)
                console.warn("scans:", root.scans());
        }
    }

    function run() {
        Config.tools.autoGameMode = true;
    }
}
