pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../themes/Import.js" as Import

// The wallpaper: which one is showing (asked from swww / hyprpaper at
// start) and setting a new one through scripts/wallpaper.sh.
Singleton {
    id: root

    property string current: ""
    property bool busy: false
    property string error: ""
    property string _pending: ""
    property bool _done: false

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

    Component.onCompleted: detect.running = true

    Process {
        id: detect
        command: ["sh", "-c", "swww query 2>/dev/null; hyprctl hyprpaper listactive 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = Import.parseSwwwQuery(text) || Import.parseHyprpaperActive(text);
                if (p !== "")
                    root.current = p;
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
