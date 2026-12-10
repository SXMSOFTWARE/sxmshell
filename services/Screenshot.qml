pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.themes
import "../core/Screenshot.js" as S
import "../core/Profile.js" as P
import "../core/UserDirs.js" as UD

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

    // The editor (modules/screenshot/ScreenshotEditor.qml): the focused
    // screen frozen into a picture, a region picked on it and drawn on.
    property bool editing: false
    property string frozen: ""
    property string frozenOutput: ""
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    // The default folder goes in the user's own (Videolar, Resimler…).
    readonly property string directory: UD.localize(Config.screenshot.directory, "~/Pictures", Paths.pictures, Paths.home)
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

    // Freeze the focused screen and open the editor on it.
    function edit() {
        if (busy || editing)
            return;
        ShellState.closeAll();
        ShellState.screenshotOpen = false;
        busy = true;
        error = "";
        _mode = "edit";
        countdown = 0;
        settle.interval = Theme.anim.medium + 120;
        settle.restart();
    }

    function _freeze(output) {
        const file = runtimeDir + "/sxmshell-freeze-" + Date.now() + ".png";
        freeze.output = output;
        freeze.file = file;
        // Older frozen pictures go; grim captures the output's real pixels.
        freeze.command = ["sh", "-c", "command -v grim >/dev/null || { echo 'grim is not installed' >&2; exit 3; }; rm -f \"$3\"/sxmshell-freeze-*.png; if [ -n \"$1\" ]; then grim -o \"$1\" -- \"$2\"; else grim -- \"$2\"; fi || exit 4", "sh", output, file, runtimeDir];
        freeze.running = true;
    }

    // The editor's picture (already written to `file`): to the clipboard
    // and/or into the screenshots folder, as Settings says (copy: put it on
    // the clipboard, save: keep a file). `force` "copy" | "save" does that one.
    function deliver(file, force) {
        const copy = force === "copy" || (force !== "save" && Config.screenshot.copy);
        const save = force === "save" || (force !== "copy" && Config.screenshot.save);
        const target = save ? directory + "/" + S.fileName(new Date()) : "";
        deliverProc.target = target;
        deliverProc.copied = copy;
        deliverProc.command = ["sh", "-c", "f=$1 t=$2; if [ \"$3\" = 1 ]; then command -v wl-copy >/dev/null || { echo 'wl-copy is not installed (wl-clipboard)' >&2; exit 3; }; wl-copy --type image/png < \"$f\" || exit 4; fi; if [ -n \"$t\" ]; then mkdir -p -- \"${t%/*}\" && cp -- \"$f\" \"$t\" || exit 4; fi; exit 0", "sh", file, target, copy ? "1" : "0"];
        deliverProc.running = true;
    }

    function closeEditor() {
        editing = false;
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
                if (root._mode === "edit")
                    return root._freeze(S.focusedOutput(monitors));
                root._run(root._mode === "window" ? S.windowBoxes(parts[0], monitors) : S.focusedOutput(monitors));
            }
        }
    }

    Process {
        id: freeze
        property string output: ""
        property string file: ""
        stderr: StdioCollector {
            id: freezeErr
        }
        onExited: code => {
            root.busy = false;
            if (code === 0) {
                root.frozen = file;
                root.frozenOutput = output;
                root.editing = true;
                return;
            }
            Qt.callLater(() => {
                root.error = freezeErr.text.trim() || "Capture failed";
                root._notify("Screenshot failed", root.error + (code === 3 ? "\nsudo pacman -S grim" : ""), "");
            });
        }
    }

    Process {
        id: deliverProc
        property string target: ""
        property bool copied: false
        stderr: StdioCollector {
            id: deliverErr
        }
        onExited: code => {
            if (code !== 0) {
                Qt.callLater(() => {
                    root.error = deliverErr.text.trim() || "Could not copy the screenshot";
                    root._notify("Screenshot failed", root.error + (code === 3 ? "\nsudo pacman -S wl-clipboard" : ""), "");
                });
                return;
            }
            if (target !== "")
                root.lastFile = target;
            const what = copied ? (target !== "" ? "Copied and saved" : "Copied to the clipboard") : "Saved";
            root._notify("Screenshot", what + (target !== "" ? "\n" + target.replace(Paths.home, "~") : ""), target);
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
