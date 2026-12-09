pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Night light via hyprsunset. The process runs exactly while the toggle is on;
// Quickshell stops it when the toggle turns off or the shell exits.
Singleton {
    id: root

    readonly property bool enabled: Config.nightLight.enabled
    readonly property bool running: proc.running
    property bool failed: false

    function toggle() {
        failed = false;
        Config.nightLight.enabled = !Config.nightLight.enabled;
    }

    Process {
        id: proc
        running: root.enabled
        command: ["hyprsunset", "-t", String(Config.nightLight.temperature)]
        onExited: code => {
            if (root.enabled && code !== 0)
                root.failed = true;
        }
    }
}
