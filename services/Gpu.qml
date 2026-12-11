pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core

// GPU usage / temperature / VRAM.
//   NVIDIA: one long-running `nvidia-smi -lms` process streams samples
//           (cheaper than spawning nvidia-smi every few seconds).
//   AMD:    sysfs files (gpu_busy_percent, hwmon, mem_info_vram_*).
//   Intel / unknown: temperature only when a sensor is found.
// Everything is optional; `available` is false when nothing is readable.
// Sampling runs only while something shows the values (acquire/release, as
// with Cava): a GPU section in the bar, or the open control center. With
// neither, nvidia-smi is not running and the card is left alone for games.
Singleton {
    id: root

    property string vendor: "none"      // nvidia | amd | intel | none
    property real usage: -1             // 0..1, -1 = unknown
    property real temp: -1              // °C
    property real vramUsed: -1          // MiB
    property real vramTotal: -1
    property string busyPath: ""
    property string tempPath: ""
    property string vramUsedPath: ""
    property string vramTotalPath: ""

    readonly property bool available: usage >= 0 || temp >= 0
    property int users: 0
    // Not while the screen is locked or off (Performance.sleeping).
    readonly property bool sampling: users > 0 && !Performance.sleeping

    function acquire() {
        users += 1;
    }
    function release() {
        users = Math.max(0, users - 1);
    }

    Process {
        running: true
        command: ["sh", Paths.script("gpu-detect.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {};
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0)
                        kv[line.substring(0, i)] = line.substring(i + 1).trim();
                }
                root.busyPath = kv.busy || "";
                root.tempPath = kv.temp || "";
                root.vramUsedPath = kv.vram_used || "";
                root.vramTotalPath = kv.vram_total || "";
                root.vendor = kv.vendor || "none";
            }
        }
    }

    // NVIDIA streaming sampler; started again if it stops (a driver reload).
    Process {
        id: nvidiaSmi
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total", "--format=csv,noheader,nounits", "-lms", String(Math.max(1000, Config.system.gpuPollInterval) * Performance.pollScale)]
        stdout: SplitParser {
            onRead: line => {
                const f = line.split(",").map(s => Number(s.trim()));
                if (f.length >= 4 && !isNaN(f[0])) {
                    root.usage = f[0] / 100;
                    root.temp = f[1];
                    root.vramUsed = f[2];
                    root.vramTotal = f[3];
                }
            }
        }
    }

    KeepRunning {
        id: nvidiaKeeper
        process: nvidiaSmi
        wanted: root.vendor === "nvidia" && root.sampling
    }

    // sysfs sampler (AMD / Intel temperature).
    Timer {
        running: root.sampling && (root.vendor === "amd" || (root.vendor === "intel" && root.tempPath !== ""))
        interval: Math.max(1000, Config.system.gpuPollInterval) * Performance.pollScale
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (root.busyPath)
                busy.reload();
            if (root.tempPath)
                tempFile.reload();
            if (root.vramUsedPath)
                vramUsedFile.reload();
            if (root.vramTotal < 0 && root.vramTotalPath)
                vramTotalFile.reload();
        }
    }

    FileView {
        id: busy
        path: root.busyPath
        onLoaded: root.usage = Number(text().trim()) / 100
    }
    FileView {
        id: tempFile
        path: root.tempPath
        onLoaded: root.temp = Number(text().trim()) / 1000
    }
    FileView {
        id: vramUsedFile
        path: root.vramUsedPath
        onLoaded: root.vramUsed = Number(text().trim()) / 1048576
    }
    FileView {
        id: vramTotalFile
        path: root.vramTotalPath
        onLoaded: root.vramTotal = Number(text().trim()) / 1048576
    }
}
