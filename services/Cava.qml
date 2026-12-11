pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../core/Cava.js" as C

// Audio levels from cava, for visualizer widgets. cava runs only while at
// least one widget holds it (acquire/release), so an idle desktop costs
// nothing. Without cava, available is false and widgets say so.
Singleton {
    id: root

    readonly property int bars: 48
    property int users: 0
    property bool missing: false
    readonly property bool available: !missing
    property var levels: C.resample([], bars)
    readonly property bool silent: C.silent(levels)

    function acquire() {
        users += 1;
    }
    function release() {
        users = Math.max(0, users - 1);
        if (users === 0)
            levels = C.resample([], bars);
    }

    Process {
        id: proc

        running: root.users > 0 && !root.missing && !Performance.sleeping
        command: ["sh", "-c", "command -v cava >/dev/null || exit 127\n" + "f=\"${XDG_RUNTIME_DIR:-/tmp}/sxmshell-cava.conf\"\n" + "printf '%s' \"$1\" > \"$f\" && exec cava -p \"$f\"", "sh", C.config(root.bars, 30)]
        stdout: SplitParser {
            onRead: data => root.levels = C.parseFrame(data, root.bars)
        }
        onExited: code => {
            if (code === 127)
                root.missing = true;
        }
    }
}
