pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/LiveWallpaper.js" as L
import "../core/Profile.js" as P

// Live wallpapers: videos from wallpaper.live.videoFolder and Wallpaper
// Engine items from Steam's workshop folder. One player runs at a time
// (scripts/live-wallpaper.sh keeps its pid); a still picture stops it.
// What is playing is remembered and started again at login.
Singleton {
    id: root

    property var items: []
    property var have: []
    property bool scanned: false
    property string error: ""
    readonly property var current: Config.wallpaper.live.current ?? ({})
    readonly property bool playing: current.path !== undefined

    function scan() {
        lister.running = false;
        lister.running = true;
    }

    function missing(item) {
        return scanned && have.indexOf(L.player(item)) < 0;
    }

    function set(item) {
        if (!item || !item.supported)
            return;
        const cmd = L.command(item, Quickshell.screens.map(s => s.name), {
            fps: Config.wallpaper.live.fps,
            mute: Config.wallpaper.live.mute,
            pauseHidden: Config.wallpaper.live.pauseHidden
        });
        error = "";
        player.command = [Paths.scripts + "/live-wallpaper.sh", "start"].concat(cmd);
        player.running = true;
        Config.wallpaper.live.current = { kind: item.kind, path: item.path, title: item.title, supported: true };
    }

    function stop() {
        if (!playing)
            return;
        Config.wallpaper.live.current = {};
        stopper.running = true;
    }

    Component.onCompleted: {
        if (playing)
            Qt.callLater(() => root.set(root.current));
    }

    Process {
        id: lister
        command: ["sh", Paths.scripts + "/live-catalog.sh", P.expandHome(Config.wallpaper.live.videoFolder, Paths.home), P.expandHome(Config.wallpaper.live.workshopFolder, Paths.home)]
        stdout: StdioCollector {
            onStreamFinished: {
                const c = L.parseCatalog(text);
                root.items = c.items;
                root.have = c.have;
                root.scanned = true;
            }
        }
    }

    Process {
        id: player
        stderr: StdioCollector {
            id: playerErr
        }
        onExited: code => {
            if (code === 0)
                return;
            root.error = playerErr.text.trim() || I18n.t("Could not start the live wallpaper");
            Config.wallpaper.live.current = {};
        }
    }

    Process {
        id: stopper
        command: [Paths.scripts + "/live-wallpaper.sh", "stop"]
    }
}
