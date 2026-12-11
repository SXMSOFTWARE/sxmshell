pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.integrations
import "../core/BrightnessParse.js" as B

// Backlight brightness through brightnessctl (laptops / internal panels).
// Desktop monitors without a backlight device simply report `available: false`.
//
// Per monitor (Settings -> Displays): `monitors` from scripts/brightness.sh,
// external screens over DDC/CI (ddcutil), the internal panel's backlight.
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

    // --- per monitor ---
    property var monitors: []
    property bool scanned: false
    // Why external monitors can't be reached (core/BrightnessParse.js).
    property string ddcNote: ""
    // output name -> value waiting to be written
    property var queue: ({})

    function refreshMonitors() {
        if (!scan.running)
            scan.running = true;
    }
    // The control for a Hyprland output: its DDC monitor, or the backlight
    // for an internal panel. null when there is none.
    function forOutput(name) {
        const ddc = monitors.find(m => m.kind === "ddc" && m.output === name);
        if (ddc)
            return ddc;
        return B.internal(name) ? (monitors.find(m => m.kind === "backlight") ?? null) : null;
    }
    function setOutput(name, v) {
        const mon = forOutput(name);
        if (!mon)
            return;
        const value = Math.max(0.01, Math.min(1, v));
        monitors = monitors.map(m => m === mon ? Object.assign({}, m, { value: value }) : m);
        if (mon.kind === "backlight")
            root.value = value;
        const q = Object.assign({}, queue);
        q[name] = value;
        queue = q;
        monitorWrite.restart();
    }

    // ddcutil takes a while: one write at a time, the latest value wins.
    Timer {
        id: monitorWrite
        interval: 250
        onTriggered: {
            if (monitorProc.running)
                return restart();
            const names = Object.keys(root.queue);
            if (!names.length)
                return;
            const name = names[0];
            const q = Object.assign({}, root.queue);
            const v = q[name];
            delete q[name];
            root.queue = q;
            const mon = root.forOutput(name);
            if (!mon)
                return restart();
            monitorProc.command = B.command(mon, v);
            monitorProc.running = true;
            if (Object.keys(q).length)
                restart();
        }
    }
    Process {
        id: monitorProc
        onExited: if (Object.keys(root.queue).length)
            monitorWrite.restart()
    }
    Process {
        id: scan
        command: ["sh", Paths.script("brightness.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                root.monitors = B.parse(text);
                root.ddcNote = B.ddcNote(text);
                root.scanned = true;
            }
        }
    }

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

    // A screen plugged in or out: the backlight may come or go, and the
    // DDC list (if it was read) is out of date.
    Connections {
        target: Compositor
        function onMonitorsChanged() {
            root.refresh();
            if (root.scanned)
                root.refreshMonitors();
        }
    }

    Component.onCompleted: refresh()
}
