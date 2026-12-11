pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/DriverStatus.js" as DS

// Is a real graphics driver running the screens? Read once at login (and
// from Settings -> System). When the screens are on the firmware's
// fallback ("Unknown-1", low resolution, the CPU drawing everything) a
// notification says why and what to do.
Singleton {
    id: root

    property var status: DS.parse("")
    readonly property var diagnosis: DS.diagnose(status)
    readonly property string state: loaded ? diagnosis.state : "unknown"
    readonly property bool problem: loaded && DS.isProblem(diagnosis.state)
    property bool loaded: false
    property bool _told: false

    function check() {
        reader.running = false;
        reader.running = true;
    }

    // English keys for I18n, shown in Settings and the notification.
    function title() {
        switch (state) {
        case "ok":
            return "The graphics driver is working";
        case "nouveau":
            return "The open NVIDIA driver (nouveau) is in use";
        case "blocked":
            return "Kernel lockdown blocks the NVIDIA driver";
        case "missing":
            return "No NVIDIA driver is installed";
        case "fallback":
            return "No graphics driver is loaded";
        }
        return "Checking the graphics driver…";
    }
    function detail() {
        switch (state) {
        case "nouveau":
            return "Screens work; games run slower than on NVIDIA's own driver.";
        case "blocked":
        case "missing":
        case "fallback":
            return "The screens run on the firmware's fallback: low resolution, one screen, and the processor draws everything (hot and slow).";
        }
        return "";
    }

    Process {
        id: reader
        command: ["sh", Paths.script("gpu-status.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                root.status = DS.parse(text);
                root.loaded = true;
                if (root.problem && !root._told) {
                    root._told = true;
                    Quickshell.execDetached(["notify-send", "-a", "SxMshell", "-u", "critical", "-i", "dialog-warning", I18n.t(root.title()), I18n.t(root.detail()) + "\n" + I18n.t("Settings → System → Graphics driver")]);
                }
            }
        }
    }
}
