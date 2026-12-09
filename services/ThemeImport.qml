pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.themes
import "../themes/Import.js" as Import

// Colors from elsewhere: the wallpaper (matugen), pywal / wallust's
// colors.json, or a base16 scheme file. Each one writes the four seeds to
// theme.colors and switches the preset to "custom". Surfaces stay graphite
// unless theme.surfaceTint says otherwise.
Singleton {
    id: root

    property bool busy: false
    property string status: ""
    property string wallpaper: Config.theme.wallpaper
    property bool matugenDone: false

    function apply(s, label) {
        if (!s) {
            status = "No colors found in " + label;
            return;
        }
        Config.theme.colors.primary = s.primary;
        Config.theme.colors.secondary = s.secondary;
        Config.theme.colors.tertiary = s.tertiary;
        Config.theme.colors.accent = s.accent;
        Config.theme.source = label;
        Config.theme.preset = "custom";
        status = "Using colors from " + label;
    }

    function reset(preset) {
        for (const k of ["primary", "secondary", "tertiary", "accent", "background", "surface"])
            Config.theme.colors[k] = "";
        Config.theme.source = "";
        Config.theme.preset = preset || "crimson";
        status = "";
    }

    // Wallpaper -> matugen. Finds the wallpaper first when none is set.
    function fromWallpaper() {
        if (busy)
            return;
        busy = true;
        status = "Reading the wallpaper";
        if (Config.theme.wallpaper !== "") {
            runMatugen(Config.theme.wallpaper);
        } else {
            detect.running = true;
        }
    }

    function runMatugen(path) {
        wallpaper = path;
        matugenDone = false;
        matugen.command = ["matugen", "image", path, "--json", "hex", "--dry-run"];
        matugen.running = true;
    }

    function fromPywal() {
        reader.kind = "pywal";
        reader.path = "";
        reader.path = Paths.home + "/.cache/wal/colors.json";
    }

    function fromBase16(file) {
        reader.kind = "base16";
        reader.path = "";
        reader.path = file.replace(/^~/, Paths.home);
    }

    Process {
        id: detect
        command: ["sh", "-c", "swww query 2>/dev/null; hyprctl hyprpaper listactive 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = Import.parseSwwwQuery(text) || Import.parseHyprpaperActive(text);
                if (p === "") {
                    root.busy = false;
                    root.status = "No wallpaper found: set its path, or run swww or hyprpaper";
                } else {
                    root.runMatugen(p);
                }
            }
        }
    }

    // Colors are applied from the output itself; the exit code only
    // explains a failure (exit and end-of-stream can arrive in any order).
    Process {
        id: matugen
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "") {
                    root.matugenDone = true;
                    root.apply(Import.parseMatugen(text, Theme.dark), "the wallpaper");
                }
            }
        }
        onExited: code => {
            if (code !== 0 && !root.matugenDone) {
                root.matugenDone = true;
                root.status = code === 127 ? "matugen is not installed (pacman -S matugen)" : "matugen could not read " + root.wallpaper;
            }
        }
        // A binary that cannot start only stops running; no exited signal.
        onRunningChanged: {
            if (running)
                return;
            root.busy = false;
            Qt.callLater(() => {
                if (!root.matugenDone)
                    root.status = "matugen did not run: is it installed? (pacman -S matugen)";
            });
        }
    }

    FileView {
        id: reader
        property string kind: ""
        printErrors: false
        onLoaded: {
            if (kind === "pywal")
                root.apply(Import.parsePywal(text()), "pywal");
            else if (kind === "base16") {
                const s = Import.parseBase16(text());
                root.apply(s, s && s.name ? s.name : "the base16 scheme");
            }
        }
        onLoadFailed: root.status = kind === "pywal" ? "No pywal colors yet (run wal -i <wallpaper>)" : "Cannot read " + path
    }
}
