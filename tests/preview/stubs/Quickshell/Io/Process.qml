import QtQuick
// Preview process: returns canned output from StubProcesses, never executes.
QtObject {
    id: root
    property var command: []
    property bool running: false
    property QtObject stdout
    property QtObject stderr
    property bool stdinEnabled: false
    signal exited(int exitCode, int exitStatus)
    signal started

    property bool _persistent: false

    onRunningChanged: {
        if (running)
            Qt.callLater(_run);
    }

    function _run() {
        if (!running)
            return;
        const o = StubProcesses.lookup(command);
        const out = o ? o.out : "";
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
            stderr.text = "";
            stderr.streamFinished();
        }
        if (o && o.persistent)
            return;
        running = false;
        exited(o ? 0 : 127, 0);
    }
}
