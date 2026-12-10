pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.integrations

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
    Timer {
        interval: 5000
        running: Config.tools.autoGameMode
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!scan.running)
            scan.running = true
        onRunningChanged: if (!running)
            root.gameRunning = false
    }
}
