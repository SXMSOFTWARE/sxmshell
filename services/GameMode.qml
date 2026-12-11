pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.integrations
import Quickshell.Hyprland

// Game mode: the performance power profile, notifications held back
// (Silent), Hyprland's animations and blur off, and staying awake.
// Everything goes back as it was when it ends. On by hand, or by itself
// while a game runs (Config.tools.autoGameMode: Steam games, Lutris,
// Heroic, gamescope, Wine).
Singleton {
    id: root

    property bool manual: false
    property bool gameRunning: false
    readonly property bool active: manual || (Config.tools.autoGameMode && gameRunning)
    property var _before: null

    function toggle() {
        manual = !manual;
        if (!manual && gameRunning && Config.tools.autoGameMode)
            Config.tools.autoGameMode = false;
    }

    onActiveChanged: active ? enter() : leave()

    function enter() {
        _before = { dnd: Config.notifications.dnd, profile: Power.profile };
        Config.notifications.dnd = true;
        if (Power.hasPerformance)
            Power.setProfile(2);
        Caffeine.held = true;
        Quickshell.execDetached(["notify-send", "-a", "SxMshell", "-u", "low", I18n.t("Game mode on"), I18n.t("Performance, silent, no animations")]);
    }
    function leave() {
        if (_before) {
            Config.notifications.dnd = _before.dnd;
            Power.setProfile(_before.profile);
        }
        _before = null;
        Caffeine.held = Profiles.active === "present";
    }

    // Is a game running? Steam's reaper, gamescope, Lutris/Heroic launched
    // wine or proton, or a process Feral gamemode registered.
    Process {
        id: scan
        command: ["sh", "-c", "pgrep -x gamescope >/dev/null || pgrep -f '[s]teamapps/common/' >/dev/null || pgrep -f '[S]teamLaunch AppId=' >/dev/null || pgrep -x wine64-preloader >/dev/null || pgrep -x wine-preloader >/dev/null || pgrep -f '[p]roton waitforexitandrun' >/dev/null"]
        onExited: code => root.gameRunning = code === 0
    }
    // Scan when a window opens or closes (a game always brings one), a
    // moment later so the process is there; not on a clock.
    Timer {
        id: settle
        interval: 1500
        onTriggered: root.rescan()
    }
    function rescan() {
        if (Config.tools.autoGameMode && !scan.running)
            scan.running = true;
    }
    Connections {
        target: Hyprland
        enabled: Config.tools.autoGameMode
        function onRawEvent(event) {
            if (event.name === "openwindow" || event.name === "closewindow")
                settle.restart();
        }
    }
    // A game that ends without its window closing (it crashed with the
    // window still mapped, say) is caught by a slow check while one runs.
    Timer {
        interval: 60000
        running: Config.tools.autoGameMode && root.gameRunning
        repeat: true
        onTriggered: root.rescan()
    }
    Connections {
        target: Config.tools
        function onAutoGameModeChanged() {
            if (Config.tools.autoGameMode)
                root.rescan();
            else
                root.gameRunning = false;
        }
    }
    Component.onCompleted: rescan()
}
