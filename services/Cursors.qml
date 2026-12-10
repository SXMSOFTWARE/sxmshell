pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.themes
import "../core/Cursor.js" as C

// The mouse cursor: the installed cursor themes, the one in use (Settings
// -> Appearance, "auto" = Bibata Modern in the theme's shade) and applying
// it with scripts/cursor.sh whenever it changes.
Singleton {
    id: root

    property var themes: []
    readonly property string current: C.pick(Config.theme.cursor, Theme.dark, themes)
    readonly property int size: C.size(Config.theme.cursorSize)
    readonly property var sizes: C.sizes()

    function start() {
        scan.running = false;
        scan.running = true;
    }

    readonly property string state_: current === "" ? "" : current + " " + size
    onState_Changed: if (state_ !== "")
        apply.restart()

    Timer {
        id: apply
        interval: 200
        onTriggered: {
            writer.running = false;
            writer.command = [Paths.scripts + "/cursor.sh", root.current, String(root.size)];
            writer.running = true;
        }
    }
    Process {
        id: writer
    }
    Process {
        id: scan
        command: ["sh", "-c", "find /usr/share/icons \"$HOME/.local/share/icons\" \"$HOME/.icons\" -mindepth 2 -maxdepth 2 -name cursors 2>/dev/null; exit 0"]
        stdout: StdioCollector {
            onStreamFinished: root.themes = C.parseThemes(text)
        }
    }
}
