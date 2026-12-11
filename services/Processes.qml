pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Processes.js" as P

// The busiest processes, for the control center's process page. The
// scanner (scripts/sxm-top.py) runs only while something holds it
// (acquire/release), so it costs nothing while the page is closed.
// end() asks the script to stop one process; the script checks that the
// pid still names the same process and that it is the user's own.
Singleton {
    id: root

    property int users: 0
    property var frame: ({
            cpu: [],
            mem: []
        })
    readonly property var byCpu: frame.cpu
    readonly property var byMem: frame.mem
    readonly property bool ready: frame.cpu.length > 0 || frame.mem.length > 0
    property string lastError: ""
    property bool failed: false
    readonly property var ending: ender.running ? ender.target : null

    signal ended(int pid)

    function acquire() {
        users += 1;
    }
    function release() {
        users = Math.max(0, users - 1);
        if (users === 0)
            frame = {
                cpu: [],
                mem: []
            };
    }
    function present(p) {
        return P.present(frame, p);
    }
    // One at a time: the page shows the row as busy meanwhile.
    function end(p, force) {
        if (!p || !p.own || ender.running)
            return;
        lastError = "";
        ender.target = p;
        ender.command = ["python3", Paths.script("sxm-top.py"), "kill", String(p.pid), String(p.start)].concat(force ? ["--force"] : []);
        ender.running = true;
    }

    Process {
        id: scanner

        running: root.users > 0 && !root.failed
        command: ["python3", Paths.script("sxm-top.py"), "--interval", "2", "--count", "8"]
        stdout: SplitParser {
            onRead: line => {
                const f = P.parse(line);
                if (f)
                    root.frame = f;
            }
        }
        // python3 missing, or the script broke: don't spin.
        onExited: code => {
            if (code !== 0 && root.users > 0)
                root.failed = true;
        }
    }

    Process {
        id: ender

        property var target: null
        onExited: code => {
            root.lastError = P.endMessage(code);
            if (code === 0 && ender.target)
                root.ended(ender.target.pid);
            ender.target = null;
        }
    }
}
