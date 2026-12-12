pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/ConfigBackups.js" as BK

// Daily copies of config.json (core/ConfigBackups.js): one the first time
// the shell runs on a day, kept for the last `keep` copies, plus one before
// each restore so a restore can be undone too.
Singleton {
    id: root

    readonly property string dir: Config.dir + "/backups"
    readonly property int keep: 10
    // [{ name, date, day }], newest first.
    property var list: []
    property bool busy: false
    // saved | restored | failed | "" (nothing yet)
    property string status: ""
    property bool started: false
    property string pendingRestore: ""

    function start() {
        if (started)
            return;
        started = true;
        lister.running = true;
    }

    function backup() {
        if (busy || !Config.ready || Config.recovered === "failed")
            return;
        busy = true;
        runner.command = BK.backupCommand(Config.path, dir, BK.name(new Date()), keep);
        runner.running = true;
    }

    // A name from `list`. The current settings are copied first.
    function restore(name) {
        if (busy || !BK.safeName(name))
            return;
        pendingRestore = name;
        backup();
    }

    function daily() {
        if (Config.ready && !busy && BK.needsDaily(list, new Date()))
            backup();
    }

    // Once a day: on start (after the list is read) and every hour after.
    Timer {
        running: root.started
        interval: 3600 * 1000
        repeat: true
        onTriggered: root.daily()
    }

    Process {
        id: lister
        command: BK.listCommand(root.dir)
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = BK.parse(text);
                root.daily();
            }
        }
    }

    Process {
        id: runner
        stdout: StdioCollector {
            id: out
        }
        onExited: code => {
            root.busy = false;
            if (code !== 0) {
                root.pendingRestore = "";
                root.status = "failed";
                return;
            }
            root.list = BK.parse(out.text);
            if (root.pendingRestore !== "") {
                const name = root.pendingRestore;
                root.pendingRestore = "";
                Config.restoreFrom(root.dir + "/" + name);
                return;
            }
            root.status = "saved";
        }
    }

    Connections {
        target: Config
        function onRestoreFinished(ok) {
            root.status = ok ? "restored" : "failed";
        }
        function onReadyChanged() {
            if (root.started)
                root.daily();
        }
    }
}
