pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/LiveWallpaper.js" as L
import "../core/Profile.js" as P

// Live wallpapers: videos from wallpaper.live.videoFolder and Wallpaper
// Engine items from Steam's workshop folder.
//   - wallpaper.live.current plays on every screen, wallpaper.live.screens
//     overrides it per screen; scripts/live-wallpaper.sh runs one player
//     per slot (L.plan) and keeps their pids.
//   - videos without a preview get a thumbnail in the cache
//     (scripts/live-thumbs.sh).
//   - fps, sound and pause changes restart the players at once.
//   - with pauseOnBattery, on battery the players stop and the item's
//     still picture shows; they start again on mains. Game mode does the
//     same (pauseInGameMode, on by default).
// What is playing is remembered and started again at login.
Singleton {
    id: root

    property var items: []
    property var have: []
    property bool scanned: false
    property string error: ""
    // Bumped when thumbnails became previews.
    property int thumbRevision: 0
    property var outputs: Quickshell.screens.map(s => s.name)
    readonly property string thumbDir: Paths.cache + "/live-thumbs"
    readonly property var current: Config.wallpaper.live.current ?? ({})
    readonly property var screens: Config.wallpaper.live.screens ?? ({})
    readonly property bool playing: current.path !== undefined || Object.keys(screens).some(k => screens[k] && screens[k].path !== undefined)
    // Also while the shell has the screens off (nothing to see).
    readonly property bool paused: L.paused(Power.usingBattery, Config.wallpaper.live, GameMode.active) || Performance.screensDark
    readonly property bool pausedOnBattery: L.paused(Power.usingBattery, Config.wallpaper.live, false)
    readonly property var opts: ({
            fps: Config.wallpaper.live.fps,
            mute: Config.wallpaper.live.mute,
            pauseHidden: Config.wallpaper.live.pauseHidden
        })
    property bool _ready: false

    function scan() {
        lister.running = false;
        lister.running = true;
    }

    function missing(item) {
        return scanned && have.indexOf(L.player(item)) < 0;
    }

    // What plays on output ("" = the default for every screen).
    function itemOn(output) {
        const own = output ? screens[output] : undefined;
        return own && own.path !== undefined ? own : current;
    }

    function isShowing(item) {
        return !!item && (current.path === item.path || Object.keys(screens).some(k => screens[k] && screens[k].path === item.path));
    }

    function remembered(item) {
        return { kind: item.kind, path: item.path, title: item.title, preview: item.preview || "", supported: true };
    }

    // Play item on every screen, or only on output.
    function set(item, output) {
        if (!item || !item.supported)
            return;
        const r = remembered(item);
        if (output) {
            const s = Object.assign({}, screens);
            s[output] = r;
            Config.wallpaper.live.screens = s;
        } else {
            Config.wallpaper.live.current = r;
            // The shared item stands for the desktop: colors follow it.
            const still = L.still(r);
            if (still !== "") {
                Config.theme.wallpaper = still;
                if (Config.wallpaper.syncColors)
                    ThemeImport.fromWallpaper();
            }
        }
        apply();
    }

    // Stop one screen's own item, or (no output) everything.
    function stop(output) {
        if (output) {
            const s = Object.assign({}, screens);
            delete s[output];
            Config.wallpaper.live.screens = s;
            apply();
            return;
        }
        if (!playing)
            return;
        Config.wallpaper.live.current = {};
        Config.wallpaper.live.screens = {};
        run([Paths.scripts + "/live-wallpaper.sh", "stop"]);
    }

    // Start the players for what is remembered (or stop them).
    function apply() {
        restartTimer.stop();
        error = "";
        const jobs = L.plan(outputs, current, screens);
        if (jobs.length === 0) {
            run([Paths.scripts + "/live-wallpaper.sh", "stop"]);
            return;
        }
        if (paused) {
            run([Paths.scripts + "/live-wallpaper.sh", "stop"]);
            const still = L.still(current.path !== undefined ? current : jobs[0].item);
            if (still !== "") {
                stillSetter.command = [Paths.scripts + "/wallpaper.sh", still, "fade", "0.5,0.5"];
                stillSetter.running = true;
            }
            return;
        }
        run([Paths.scripts + "/live-wallpaper.sh", "play"].concat(L.playArgs(jobs, opts)));
    }

    // One live-wallpaper.sh at a time, so a stop never overtakes a play;
    // while one runs only the latest request waits.
    property var _next: null
    function run(cmd) {
        if (player.running) {
            _next = cmd;
            return;
        }
        player.command = cmd;
        player.running = true;
    }

    // Settings and screens change in bursts: restart once.
    onOptsChanged: if (_ready && playing)
        restartTimer.restart()
    onPausedChanged: if (_ready && playing)
        restartTimer.restart()
    // A screen came or went: its players change too.
    onOutputsChanged: if (_started && playing)
        restartTimer.restart()

    // At login the settings file and the screens may come after this
    // service: what is remembered starts once both are there.
    property bool _started: false
    readonly property bool _canStart: _ready && Config.ready && outputs.length > 0
    function _startOnce() {
        if (_started || !_canStart)
            return;
        _started = true;
        if (playing)
            restartTimer.restart();
    }
    function start() {
        _startOnce();
    }
    on_CanStartChanged: _startOnce()
    // Set later (the settings file read again…): it starts. set() and
    // apply() stop this timer themselves, so nothing starts twice.
    onPlayingChanged: {
        if (!_started)
            _startOnce();
        else if (playing)
            restartTimer.restart();
    }

    Component.onCompleted: {
        _ready = true;
        _startOnce();
    }

    Timer {
        id: restartTimer
        interval: 300
        onTriggered: root.apply()
    }

    Process {
        id: lister
        command: ["sh", Paths.scripts + "/live-catalog.sh", P.expandHome(Config.wallpaper.live.videoFolder, Paths.home), P.expandHome(Config.wallpaper.live.workshopFolder, Paths.home)]
        stdout: StdioCollector {
            onStreamFinished: {
                const c = L.parseCatalog(text);
                const t = L.withThumbs(c.items, root.thumbDir);
                root.items = t.items;
                root.have = c.have;
                root.scanned = true;
                if (t.jobs.length > 0) {
                    thumbs.command = ["sh", Paths.scripts + "/live-thumbs.sh"].concat(t.jobs);
                    thumbs.running = true;
                }
            }
        }
    }

    Process {
        id: thumbs
        stdout: StdioCollector {
            onStreamFinished: {
                const next = L.applyThumbs(root.items, text);
                if (next !== root.items) {
                    root.items = next;
                    root.thumbRevision++;
                }
            }
        }
    }

    Process {
        id: player
        stderr: StdioCollector {
            id: playerErr
        }
        onExited: code => {
            if (code !== 0)
                root.error = playerErr.text.trim() || I18n.t("Could not start the live wallpaper");
            if (root._next !== null) {
                const next = root._next;
                root._next = null;
                Qt.callLater(() => root.run(next));
            }
        }
    }

    Process {
        id: stillSetter
    }
}
