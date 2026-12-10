pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../core/Disks.js" as D

// Other disks and partitions (Settings -> Disks): listed with lsblk, mounted
// and unmounted with udisksctl (polkit asks for the password when a disk
// needs it), and the ones marked "at login" mounted when the shell starts.
Singleton {
    id: root

    property var list: []
    property bool loading: false
    property string error: ""
    // The path a mount/unmount is running for.
    property string busyPath: ""
    property bool _autoDone: false

    readonly property var others: list.filter(d => !d.system)

    function refresh() {
        loading = true;
        lsblk.running = false;
        lsblk.running = true;
    }

    function mount(path) {
        _udisks("mount", path);
    }

    function unmount(path) {
        _udisks("unmount", path);
    }

    function open(mountpoint) {
        if (mountpoint)
            Quickshell.execDetached(["xdg-open", mountpoint]);
    }

    function atLogin(uuid) {
        return (Config.disks.autoMount || []).indexOf(uuid) >= 0;
    }

    function setAtLogin(uuid, on) {
        if (!uuid)
            return;
        const l = (Config.disks.autoMount || []).filter(u => u !== uuid);
        if (on)
            l.push(uuid);
        Config.disks.autoMount = l;
    }

    function _udisks(verb, path) {
        if (busyPath !== "" || !/^\/dev\/[A-Za-z0-9._\/-]+$/.test(path))
            return;
        busyPath = path;
        error = "";
        udisks.command = ["sh", "-c", "command -v udisksctl >/dev/null || { echo 'udisksctl is not installed (sudo pacman -S udisks2)' >&2; exit 3; }; udisksctl \"$1\" -b \"$2\"", "sh", verb, path];
        udisks.running = true;
    }

    // Mount what is marked "at login", once, after the first listing.
    function _autoMount() {
        if (_autoDone)
            return;
        _autoDone = true;
        const paths = D.toMount(list, Config.disks.autoMount || []);
        if (paths.length === 0)
            return;
        autoProc.command = ["sh", "-c", "command -v udisksctl >/dev/null || exit 0; for p; do udisksctl mount -b \"$p\" >/dev/null; done; exit 0", "sh"].concat(paths);
        autoProc.running = true;
    }

    property Connections _ready: Connections {
        target: Config
        function onReadyChanged() {
            if (Config.ready)
                root.refresh();
        }
    }
    Component.onCompleted: if (Config.ready)
        refresh()

    property Process lsblk: Process {
        command: ["lsblk", "-J", "-b", "-o", "NAME,PATH,TYPE,SIZE,FSTYPE,LABEL,UUID,MODEL,RM,MOUNTPOINTS"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = D.parse(text);
                root.loading = false;
                root._autoMount();
            }
        }
        onExited: code => {
            if (code !== 0)
                root.loading = false;
        }
    }

    property Process udisks: Process {
        stderr: StdioCollector {
            id: udisksErr
        }
        onExited: code => {
            root.busyPath = "";
            if (code !== 0)
                Qt.callLater(() => root.error = (udisksErr.text.trim().split("\n").pop() || "udisksctl failed").replace(/^Error [^:]*: /, ""));
            root.refresh();
        }
    }

    property Process autoProc: Process {
        onExited: root.refresh()
    }
}
