pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core

// CPU, memory, swap, CPU temperature and uptime from /proc and /sys.
// One timer drives every sample; files are read in-process (no spawning).
// It runs only while something shows the figures (acquire/release, or a
// Hold), and not while the screen is locked or off.
Singleton {
    id: root

    property real cpu: 0                // 0..1
    property int cpuCores: 0
    property real memTotal: 0           // KiB
    property real memUsed: 0
    property real swapTotal: 0
    property real swapUsed: 0
    property real cpuTemp: -1           // °C, -1 = unavailable
    property real uptime: 0             // seconds
    property string tempPath: ""

    readonly property real memPercent: memTotal > 0 ? memUsed / memTotal : 0
    readonly property real swapPercent: swapTotal > 0 ? swapUsed / swapTotal : 0
    readonly property bool hasTemp: cpuTemp >= 0

    property int users: 0
    readonly property bool sampling: users > 0 && !Performance.sleeping

    function acquire() {
        users += 1;
    }
    function release() {
        users = Math.max(0, users - 1);
    }

    property var _prevTotal: 0
    property var _prevIdle: 0

    Timer {
        interval: Math.max(500, Config.system.pollInterval) * Performance.pollScale
        running: root.sampling
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            uptimeFile.reload();
            if (root.tempPath !== "")
                temp.reload();
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const lines = text().split("\n");
            const f = lines[0].trim().split(/\s+/).slice(1).map(Number);
            // user nice system idle iowait irq softirq steal
            const idle = f[3] + (f[4] || 0);
            const total = f.slice(0, 8).reduce((a, b) => a + (b || 0), 0);
            const dt = total - root._prevTotal;
            const di = idle - root._prevIdle;
            if (root._prevTotal > 0 && dt > 0)
                root.cpu = Math.max(0, Math.min(1, 1 - di / dt));
            root._prevTotal = total;
            root._prevIdle = idle;
            root.cpuCores = lines.filter(l => /^cpu\d+/.test(l)).length;
        }
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const v = {};
            for (const line of text().split("\n")) {
                const m = line.match(/^(\w+):\s+(\d+)/);
                if (m)
                    v[m[1]] = Number(m[2]);
            }
            root.memTotal = v.MemTotal || 0;
            root.memUsed = (v.MemTotal || 0) - (v.MemAvailable || 0);
            root.swapTotal = v.SwapTotal || 0;
            root.swapUsed = (v.SwapTotal || 0) - (v.SwapFree || 0);
        }
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: root.uptime = Number(text().split(" ")[0]) || 0
    }

    FileView {
        id: temp
        path: root.tempPath
        onLoaded: {
            const milli = Number(text().trim());
            root.cpuTemp = isNaN(milli) ? -1 : milli / 1000;
        }
    }

    // Locate the CPU temperature sensor once at startup.
    Process {
        running: true
        command: ["sh", Paths.script("find-cpu-temp.sh")]
        stdout: StdioCollector {
            onStreamFinished: root.tempPath = text.trim()
        }
    }
}
