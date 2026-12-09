pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.themes
import "../core/Screenshot.js" as S
import "../core/Profile.js" as P

// Screenshots with grim + slurp (scripts/screenshot.sh does the capture).
//   capture("region" | "window" | "screen")
// Popups close first, so they are never in the picture.
Singleton {
    id: root

    property bool busy: false
    // Seconds left of the capture delay (0 when not counting down).
    property int countdown: 0
    property string lastFile: ""
    property string error: ""
    property string _mode: ""

    readonly property string directory: P.expandHome(Config.screenshot.directory, Paths.home)
    readonly property string scratchFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/sxmshell-screenshot.png"

    function capture(mode) {
        if (busy || ["region", "window", "screen"].indexOf(mode) < 0)
            return;
        ShellState.closeAll();
        ShellState.screenshotOpen = false;
        busy = true;
        error = "";
        _mode = mode;
        countdown = Math.max(0, Config.screenshot.delay);
        // Let the closing popups finish their animation before grim runs.
        settle.interval = Theme.anim.medium + 120;
        if (countdown > 0)
            tick.restart();
        else
            settle.restart();
    }

    function _run(target) {
        const file = Config.screenshot.save ? directory + "/" + S.fileName(new Date()) : scratchFile;
        shot.command = [Paths.scripts + "/screenshot.sh", _mode, target, file, Config.screenshot.copy ? "1" : "0", Config.screenshot.editor];
        shot.running = true;
    }

    function _notify(summary, body, image) {
        const cmd = ["notify-send", "-a", "Screenshot", "-u", "low"];
        if (image)
            cmd.push("-i", image);
        Quickshell.execDetached(cmd.concat([summary, body]));
    }

    Timer {
        id: tick
        interval: 1000
        repeat: true
        onTriggered: {
            root.countdown -= 1;
            if (root.countdown <= 0) {
                stop();
                settle.restart();
            }
        }
    }

    Timer {
        id: settle
        onTriggered: {
            if (root._mode === "region")
                root._run("");
            else
                windows.running = true;
        }
    }

    // Windows on screen (for slurp -r) and the focused output.
    Process {
        id: windows
        command: ["sh", "-c", "hyprctl -j clients; printf '\\036'; hyprctl -j monitors"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\x1e");
                const monitors = parts[1] || "[]";
                root._run(root._mode === "window" ? S.windowBoxes(parts[0], monitors) : S.focusedOutput(monitors));
            }
        }
    }

    Process {
        id: shot
        stdout: StdioCollector {
            onStreamFinished: {
                const file = text.trim();
                if (file === "")
                    return;
                root.busy = false;
                root.lastFile = file;
                const saved = Config.screenshot.save;
                const what = Config.screenshot.copy ? (saved ? "Copied and saved" : "Copied to the clipboard") : "Saved";
                root._notify("Screenshot", what + (saved ? "\n" + file.replace(Paths.home, "~") : ""), file);
            }
        }
        stderr: StdioCollector {
            id: shotErr
        }
        onExited: code => {
            if (code === 0)
                return;
            root.busy = false;
            if (code === 2)
                return; // cancelled in slurp
            // stderr may still be arriving when exited fires.
            Qt.callLater(() => {
                root.error = shotErr.text.trim() || "Capture failed";
                root._notify("Screenshot failed", root.error + (code === 3 ? "\nsudo pacman -S grim slurp" : ""), "");
            });
        }
    }
}
