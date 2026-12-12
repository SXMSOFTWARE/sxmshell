pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../core/Cava.js" as C

// Audio levels from cava, for visualizer widgets. cava runs only while at
// least one widget holds it (acquire/release), so an idle desktop costs
// nothing. Without cava, available is false and widgets say so.
//
// It listens to the default output's monitor through pipewire-pulse first,
// then PipeWire's own capture. If cava stops it is started again; if sound
// plays and the bars stay flat for a while, the other input is tried; and a
// new default output (headphones, HDMI) starts it again on that device.
Singleton {
    id: root

    readonly property int bars: 48
    property int users: 0
    property bool missing: false
    readonly property bool available: !missing
    property var levels: C.resample([], bars)
    readonly property bool silent: C.silent(levels)

    // "pulse" or "pipewire"; the one that last worked is kept.
    property string method: "pulse"
    readonly property string sinkName: Audio.sink?.name ?? ""
    readonly property bool wanted: users > 0 && !missing && !Performance.sleeping
    // Something is playing sound (a player, or any app's output stream).
    readonly property bool soundPlaying: Media.playing || Audio.streams.length > 0
    property bool heard: false
    property int failures: 0
    // The run the shell itself stopped (by number): its exit is no failure.
    property real stoppedRun: -1

    function acquire() {
        users += 1;
    }
    function release() {
        users = Math.max(0, users - 1);
        if (users === 0)
            levels = C.resample([], bars);
    }

    function restart() {
        if (proc.running) {
            stoppedRun = proc.runs;
            proc.running = false;
        }
        if (wanted)
            Qt.callLater(() => proc.running = root.wanted);
    }
    function switchInput(why) {
        method = C.nextInput(method);
        console.info("cava:", why + ", listening through", method, "now");
        restart();
    }

    onWantedChanged: {
        failures = 0;
        if (!wanted && proc.running)
            stoppedRun = proc.runs;
        proc.running = wanted;
        if (!wanted)
            levels = C.resample([], bars);
    }
    onSinkNameChanged: if (proc.running)
        restart()

    Process {
        id: proc

        property real startedAt: 0
        property int runs: 0

        command: ["sh", "-c", "command -v cava >/dev/null || exit 127\n" + "f=\"${XDG_RUNTIME_DIR:-/tmp}/sxmshell-cava.conf\"\n" + "printf '%s' \"$1\" > \"$f\" && exec cava -p \"$f\"", "sh", C.config(root.bars, 30, C.input(root.method, root.sinkName))]
        stdout: SplitParser {
            onRead: data => {
                root.levels = C.parseFrame(data, root.bars);
                if (!root.silent) {
                    root.heard = true;
                    root.failures = 0;
                }
            }
        }
        onRunningChanged: {
            if (running) {
                startedAt = Date.now();
                runs += 1;
                root.heard = false;
            }
        }
        onExited: code => {
            if (code === 127) {
                root.missing = true;
                return;
            }
            // Stopped on purpose, or a new run already going.
            if (!root.wanted || running || root.stoppedRun === runs)
                return;
            // Died within seconds: this input does not work here.
            if (Date.now() - startedAt < 4000 && !root.heard)
                root.method = C.nextInput(root.method);
            root.failures += 1;
            again.interval = Math.min(30000, 1000 * Math.pow(2, Math.min(5, root.failures - 1)));
            again.restart();
        }
    }

    // cava stopped while still wanted: start it again, waiting longer each time.
    Timer {
        id: again
        onTriggered: if (root.wanted && !proc.running)
            proc.running = true
    }

    // Sound plays but every bar stays flat: try the other input, at most
    // once per input and output device (a quiet song should not flip it
    // back and forth).
    property var flatTried: []
    readonly property string inputKey: sinkName + "/" + method
    Timer {
        interval: 8000
        repeat: true
        running: proc.running && root.soundPlaying && !root.heard && root.flatTried.indexOf(root.inputKey) < 0
        onTriggered: {
            if (root.heard || !root.soundPlaying)
                return;
            root.flatTried = root.flatTried.concat([root.inputKey]);
            root.switchInput("sound plays but no levels came in");
        }
    }
}
