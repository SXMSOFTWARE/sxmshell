pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Backlight brightness through brightnessctl (laptops / internal panels).
// Desktop monitors without a backlight device simply report `available: false`.
Singleton {
    id: root

    property bool available: false
    property real value: 0              // 0..1
    property string device: ""

    function refresh() {
        if (!readProc.running)
            readProc.running = true;
    }

    function set(v) {
        const clamped = Math.max(0.01, Math.min(1, v));
        value = clamped;
        pending = clamped;
        writeDebounce.restart();
    }

    property real pending: 0

    Timer {
        id: writeDebounce
        interval: 60
        onTriggered: {
            if (writeProc.running)
                return restart();
            writeProc.command = ["brightnessctl", "-q", "set", Math.round(root.pending * 100) + "%"];
            writeProc.running = true;
        }
    }

    Process {
        id: readProc
        // name,class,current,percent,max
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\n")[0]?.split(",") ?? [];
                if (f.length >= 5 && Number(f[4]) > 0) {
                    root.device = f[0];
                    root.value = Number(f[2]) / Number(f[4]);
                    root.available = true;
                } else {
                    root.available = false;
                }
            }
        }
        onExited: code => {
            if (code !== 0)
                root.available = false;
        }
    }

    Process {
        id: writeProc
    }

    Component.onCompleted: refresh()
}
