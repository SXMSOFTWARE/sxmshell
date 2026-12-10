import QtQuick
import Quickshell
// Preview process: returns canned output from StubProcesses, never executes.
QtObject {
    id: root
    property var command: []
    property bool running: false
    property QtObject stdout
    property QtObject stderr
    property bool stdinEnabled: false
    // Like the real one: the pid while it runs (a made-up one here).
    readonly property int processId: running ? 4242 : 0
    signal exited(int exitCode, int exitStatus)
    signal started

    property bool _persistent: false
    // The command line as it was when the process started.
    property var _cmd: []

    property Timer _delay: Timer {
        onTriggered: root._run()
    }

    // `missing: true` behaves like a binary that is not installed: the real
    // Process only stops running, it never emits exited. `delay` (ms)
    // keeps it running for a while. `code` and `err` set the exit code and
    // stderr text.
    onRunningChanged: {
        if (!running)
            return;
        _cmd = command.slice();
        StubDesktop.started = StubDesktop.started.concat([_cmd.join(" ")]);
        const o = StubProcesses.lookup(_cmd);
        if (o && o.delay) {
            _delay.interval = o.delay;
            _delay.restart();
        } else {
            Qt.callLater(_run);
        }
    }

    // Like the real one: a signal to a running process ends it.
    property var signals: []
    function signal(sig) {
        if (!running)
            return;
        signals = signals.concat([sig]);
        running = false;
        exited(0, 0);
    }

    function _run() {
        if (!running)
            return;
        const o = StubProcesses.lookup(_cmd);
        if (o && o.missing) {
            running = false;
            return;
        }
        const out = o ? o.out.split("$REPO").join(StubDesktop.repoDir).split("$CATALOG").join(StubDesktop.widgetCatalog) : "";
        if (stdout) {
            if (("text" in stdout)) {
                stdout.text = out;
                stdout.streamFinished();
            } else if (stdout.read) {
                for (const l of out.split("\n"))
                    if (l !== "")
                        stdout.read(l);
            }
        }
        if (stderr && ("text" in stderr)) {
            stderr.text = o && o.err ? o.err : "";
            stderr.streamFinished();
        }
        if (o && o.persistent)
            return;
        running = false;
        exited(o ? (o.code || 0) : 127, 0);
    }
}
