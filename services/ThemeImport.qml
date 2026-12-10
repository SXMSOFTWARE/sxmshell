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
        command: ["sh", "-c", "swww query 2>/dev/null || awww query 2>/dev/null; hyprctl hyprpaper listactive 2>/dev/null"]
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

    // ------------------------------------------------------ theme files
    // Export the look to the themes folder, import one back (only values
    // that check out, themes/Import.js), undo the last import.
    readonly property string themesDir: (Quickshell.env("XDG_DATA_HOME") || (Paths.home + "/.local/share")) + "/sxmshell/themes"
    property var saved: []
    property string _undo: ""
    readonly property bool canUndo: _undo !== ""

    function current() {
        const t = { colors: {} };
        for (const k in Import.THEME_KEYS)
            t[k] = Config.theme[k];
        for (const k of Import.COLOR_KEYS)
            t.colors[k] = Config.theme.colors[k];
        return t;
    }
    function exportTheme(name) {
        const path = themesDir + "/" + Import.themeFileName(name);
        writer.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s\\n' \"$2\" > \"$1\"", "sh", path, Import.exportTheme(current(), name)];
        writer.path = path;
        writer.running = true;
    }
    function listThemes() {
        lister.running = false;
        lister.running = true;
    }
    function importFile(path) {
        const p = String(path || "").trim().replace(/^~(?=\/)/, Paths.home);
        if (p === "")
            return;
        fileReader.path = p;
        fileReader.command = ["cat", "--", p];
        fileReader.running = true;
    }
    function applyTheme(r) {
        _undo = JSON.stringify(current());
        const t = r.theme;
        for (const k in t)
            if (k !== "colors")
                Config.theme[k] = t[k];
        for (const k of Import.COLOR_KEYS)
            Config.theme.colors[k] = (t.colors ?? {})[k] ?? "";
        if (t.preset === undefined && Import.COLOR_KEYS.some(k => Config.theme.colors[k] !== ""))
            Config.theme.preset = "custom";
        Config.theme.source = "theme file: " + (r.name || "unnamed");
        status = I18n.t("Using the theme %1", [r.name || I18n.t("unnamed")]) + (r.errors.length ? " " + I18n.t("(skipped %1)", [r.errors.join("; ")]) : "");
    }
    function undo() {
        if (!canUndo)
            return;
        const t = JSON.parse(_undo);
        _undo = "";
        for (const k in t)
            if (k !== "colors")
                Config.theme[k] = t[k];
        for (const k of Import.COLOR_KEYS)
            Config.theme.colors[k] = t.colors[k];
        status = I18n.t("Back to the previous look");
    }

    Process {
        id: writer
        property string path: ""
        onExited: code => {
            root.status = code === 0 ? I18n.t("Saved %1", [writer.path.replace(Paths.home, "~")]) : I18n.t("Could not write %1", [writer.path]);
            root.listThemes();
        }
    }
    Process {
        id: lister
        command: ["sh", "-c", "find \"$1\" -maxdepth 1 -name '*.json' 2>/dev/null | sort", "sh", root.themesDir]
        stdout: StdioCollector {
            onStreamFinished: root.saved = text.split("\n").filter(l => l !== "").map(f => ({ path: f, name: f.slice(f.lastIndexOf("/") + 1).replace(/\.json$/, "") }))
        }
    }
    Process {
        id: fileReader
        property string path: ""
        stdout: StdioCollector {
            id: fileText
        }
        onExited: code => {
            if (code !== 0) {
                root.status = I18n.t("Could not read %1", [fileReader.path]);
                return;
            }
            const r = Import.parseThemeFile(fileText.text);
            if (Object.keys(r.theme).length === 0) {
                root.status = I18n.t("Not used: %1", [r.errors.join("; ") || I18n.t("nothing in it")]);
                return;
            }
            root.applyTheme(r);
        }
    }

    Component.onCompleted: listThemes()
}
