pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../core/Cava.js" as C

// Audio levels from cava, for visualizer widgets. cava runs only while at
// least one widget holds it (acquire/release), so an idle desktop costs
// nothing. Without cava, available is false and widgets say so.
//
// It listens to the default output's monitor through pipewire-pulse first,
// then PipeWire's own capture. If cava stops it is started again; if sound
// plays and the bars stay flat for a while, the other input is tried; and a
// new default output (headphones, HDMI) starts it again on that device.
//
// When a song stops at once, cava can keep printing its last frame, or stop
// printing: the bars would stay at their last height. A frame that holds
// still for half a second (C.heldCount), cava stopping, or no frame for 1.5 s
// while nothing plays lets the bars fall to rest; if sound plays and cava
// stays stuck, it is started again.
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
    // The last frame cava printed, how many in a row held still, and
    // whether the bars are falling instead of following cava.
    property var lastFrame: []
    property int held: 0
    property bool stale: false
    property real stuckRestartAt: 0
    property real lastFrameAt: 0
    // The run the shell itself stopped (by number): its exit is no failure.
    property real stoppedRun: -1

    function resetFrames() {
        lastFrame = [];
        held = 0;
        stale = false;
    }

    // One line from cava.
    function feed(line) {
        const frame = C.parseFrame(line, bars);
        held = C.heldCount(lastFrame, frame, held);
        lastFrame = frame;
        lastFrameAt = Date.now();
        if (C.stuck(held)) {
            // The input stopped: the bars fall (see `fall`).
            stale = true;
            return;
        }
        stale = false;
        levels = frame;
        if (!silent) {
            heard = true;
            failures = 0;
        }
    }

    function acquire() {
        users += 1;
    }
    function release() {
        users = Math.max(0, users - 1);
        if (users === 0) {
            levels = C.resample([], bars);
            resetFrames();
        }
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
        if (!wanted) {
            levels = C.resample([], bars);
            resetFrames();
        }
    }
    onSinkNameChanged: if (proc.running)
        restart()
    // Settings -> Layout -> Audio visualizer -> Smoothing.
    readonly property string smoothing: Config.visualizer.smoothing
    onSmoothingChanged: if (proc.running)
        restart()

    Process {
        id: proc

        property real startedAt: 0
        property int runs: 0

        command: ["sh", "-c", "command -v cava >/dev/null || exit 127\n" + "f=\"${XDG_RUNTIME_DIR:-/tmp}/sxmshell-cava.conf\"\n" + "printf '%s' \"$1\" > \"$f\" && exec cava -p \"$f\"", "sh", C.config(root.bars, 30, C.input(root.method, root.sinkName), root.smoothing)]
        stdout: SplitParser {
            onRead: data => root.feed(data)
        }
        onRunningChanged: {
            if (running) {
                startedAt = Date.now();
                runs += 1;
                root.heard = false;
                root.resetFrames();
            } else {
                root.stale = true;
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

    // Nothing plays and no frame came for a while: the bars fall instead of
    // staying where they were.
    Timer {
        interval: 500
        repeat: true
        running: proc.running && !root.soundPlaying && !root.silent && !root.stale
        onTriggered: if (Date.now() - root.lastFrameAt > 1500)
            root.stale = true
    }
    Timer {
        id: fall
        interval: 33
        repeat: true
        running: root.stale && root.users > 0 && !root.silent
        onTriggered: root.levels = C.decay(root.levels, 0.78)
    }
    // Sound plays again but cava stays stuck: start it again, at most once
    // every 30 s (a held note should not restart it over and over).
    Timer {
        interval: 2500
        running: root.stale && proc.running && root.soundPlaying
        onTriggered: {
            if (Date.now() - root.stuckRestartAt < 30000)
                return;
            root.stuckRestartAt = Date.now();
            console.info("cava: levels stopped moving while sound plays, starting it again");
            root.restart();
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
