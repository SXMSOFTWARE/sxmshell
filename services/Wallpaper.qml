pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.integrations
import "../themes/Import.js" as Import
import "../core/Wallpaper.js" as W

// The wallpaper: which one is showing (asked from swww / hyprpaper at
// start) and setting a new one through scripts/wallpaper.sh.
Singleton {
    id: root

    property string current: ""
    property bool busy: false
    property string error: ""
    property string _pending: ""
    property bool _done: false

    // Per-workspace pictures (wallpaper.perWorkspace): what each screen
    // shows, and the workspace on each screen.
    property var shown: ({})
    readonly property var screensNow: Quickshell.screens.map(s => ({ name: s.name, workspace: Compositor.activeWorkspaceOn(s) }))
    property var _queue: []

    onScreensNowChanged: if (Config.wallpaper.perWorkspace)
        switchTimer.restart()
    // Turned off: every screen goes back to the shared wallpaper.
    readonly property bool _perWorkspace: Config.wallpaper.perWorkspace
    on_PerWorkspaceChanged: {
        if (_perWorkspace) {
            applyWorkspaces();
            return;
        }
        if (LiveWallpaper.playing)
            return;
        for (const g of W.groupByPath(W.workspaceChanges(screensNow, {}, current, shown)))
            enqueue({ path: g.path, outputs: g.outputs, pos: "0.5,0.5", type: "fade" });
    }

    // Set path for the workspace on screen (not the shared wallpaper).
    function setForWorkspace(path, screen, pos) {
        if (!path || !screen)
            return;
        LiveWallpaper.stop();
        const ws = String(Compositor.activeWorkspaceOn(screen));
        const map = Object.assign({}, Config.wallpaper.workspaces);
        map[ws] = path;
        Config.wallpaper.workspaces = map;
        enqueue({ path: path, outputs: [screen.name], pos: pos || "0.5,0.5", type: Config.wallpaper.transition });
    }
    function clearWorkspace(ws) {
        const map = Object.assign({}, Config.wallpaper.workspaces);
        delete map[String(ws)];
        Config.wallpaper.workspaces = map;
        applyWorkspaces();
    }
    function applyWorkspaces() {
        if (!Config.wallpaper.perWorkspace || LiveWallpaper.playing)
            return;
        for (const g of W.groupByPath(W.workspaceChanges(screensNow, Config.wallpaper.workspaces, current, shown)))
            enqueue({ path: g.path, outputs: g.outputs, pos: "0.5,0.5", type: "fade" });
    }
    function enqueue(job) {
        const s = Object.assign({}, shown);
        for (const o of job.outputs)
            s[o] = job.path;
        shown = s;
        _queue = _queue.concat([job]);
        if (!wsApply.running)
            nextJob();
    }
    function nextJob() {
        if (_queue.length === 0)
            return;
        const job = _queue[0];
        _queue = _queue.slice(1);
        wsApply.command = [Paths.scripts + "/wallpaper.sh", job.path, job.type, job.pos, job.outputs.join(",")];
        wsApply.running = true;
    }

    Timer {
        id: switchTimer
        interval: 120
        onTriggered: root.applyWorkspaces()
    }

    Process {
        id: wsApply
        onExited: Qt.callLater(root.nextJob)
    }

    // pos: where the transition starts, "x,y" fractions from the bottom left.
    function set(path, pos) {
        if (!path || busy)
            return;
        // A picture replaces a live wallpaper.
        LiveWallpaper.stop();
        busy = true;
        error = "";
        _done = false;
        _pending = path;
        apply.command = [Paths.scripts + "/wallpaper.sh", path, Config.wallpaper.transition, pos || "0.5,0.5"];
        apply.running = true;
    }

    // The shell's own picture, shown when nothing else was ever set.
    readonly property string defaultPath: Paths.shellDir + "/assets/wallpapers/sxm-default.jpg"

    // At login nothing may be showing yet (swww-daemon isn't running, or
    // Hyprland's own wallpaper is): put the last picture back, else ours.
    function startup(detected) {
        const live = Object.keys(Config.wallpaper.live.current || {}).length > 0;
        const pick = W.startupPick(detected, Config.theme.wallpaper, live, defaultPath);
        if (pick !== "")
            set(pick);
    }

    property bool _detectStarted: false
    function _detect() {
        if (_detectStarted || !Config.ready)
            return;
        _detectStarted = true;
        detect.running = true;
    }
    Component.onCompleted: _detect()
    property Connections _ready: Connections {
        target: Config
        function onReadyChanged() {
            root._detect();
        }
    }

    Process {
        id: detect
        command: ["sh", "-c", "swww query 2>/dev/null; hyprctl hyprpaper listactive 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = Import.parseSwwwQuery(text) || Import.parseHyprpaperActive(text);
                if (p !== "") {
                    root.current = p;
                    const s = {};
                    for (const scr of Quickshell.screens)
                        s[scr.name] = p;
                    root.shown = s;
                    root.applyWorkspaces();
                } else {
                    root.startup("");
                }
            }
        }
    }

    Process {
        id: apply
        stderr: StdioCollector {
            id: applyErr
        }
        onExited: code => {
            root._done = true;
            root.busy = false;
            if (code !== 0) {
                Qt.callLater(() => root.error = applyErr.text.trim() || "Could not set the wallpaper");
                return;
            }
            root.current = root._pending;
            // Every screen shows it now; screens on a workspace with its
            // own picture get that back.
            const s = {};
            for (const scr of Quickshell.screens)
                s[scr.name] = root._pending;
            root.shown = s;
            root.applyWorkspaces();
            // Colors follow the wallpaper the user just picked.
            Config.theme.wallpaper = root._pending;
            if (Config.wallpaper.syncColors)
                ThemeImport.fromWallpaper();
        }
        // sh always starts, but keep the picker usable if it somehow does not.
        onRunningChanged: if (!running)
            Qt.callLater(() => {
                if (!root._done) {
                    root.busy = false;
                    root.error = "Could not run scripts/wallpaper.sh";
                }
            })
    }
}
