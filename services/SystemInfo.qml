pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../core/Arch.js" as Arch

// Kernel, host, distribution and installed package count, read once at
// start (and on refresh()). Shown in the control center's fetch block.
Singleton {
    id: root

    property string kernel: ""
    property string host: ""
    property string distro: ""
    property string distroId: ""
    property int packages: 0
    readonly property bool isArch: distroId === "arch" || distroId === "endeavouros" || distroId === "cachyos" || distroId === "manjaro"

    function refresh() {
        if (!probe.running)
            probe.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: probe
        command: ["sh", "-c", "uname -r; cat /proc/sys/kernel/hostname; grep -E '^(ID|PRETTY_NAME)=' /etc/os-release; (pacman -Qq 2>/dev/null | wc -l)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const i = Arch.parseSysInfo(text);
                root.kernel = i.kernel;
                root.host = i.host;
                root.distro = i.distro;
                root.distroId = i.distroId;
                root.packages = i.packages;
            }
        }
    }
}
