pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/Phone.js" as P

// Phone link through KDE Connect: the paired phone, its battery, ring /
// ping / send a file or text. The phone's notifications come through
// KDE Connect's own desktop notifications, so they land in the shell's
// notification list by themselves.
Singleton {
    id: root

    property bool available: false
    property var devices: []
    readonly property var device: P.pick(devices, Config.phone.device)
    readonly property bool connected: device !== null && device.reachable && device.paired
    readonly property string batteryIcon: device ? P.batteryIcon(device.charge, device.charging) : "smartphone"
    property string lastError: ""
    // Why no phone shows up (core/Phone.js problem()), from phone.sh check.
    property var health: P.parseCheck("")
    readonly property string problem: P.problem(health, devices)
    readonly property string portOwner: P.portOwner(health)
    readonly property string fixCommand: problem === "firewall" ? P.firewallCommand(health.firewall) : ""

    // kdeconnect-cli -l waits two seconds for phones to answer, and D-Bus
    // talks often while a phone is connected, so a running list is left to
    // finish (a new one would kill it every time) and runs once more after.
    property bool _listAgain: false
    function refresh() {
        if (!Config.phone.enabled)
            return;
        if (lister.running) {
            _listAgain = true;
            return;
        }
        lister.running = true;
    }
    function _run(args) {
        if (!device)
            return;
        runner.running = false;
        runner.command = ["sh", Paths.script("phone.sh")].concat(args);
        runner.running = true;
    }
    function ring() {
        _run(["ring", device?.id ?? ""]);
    }
    function ping() {
        _run(["ping", device?.id ?? ""]);
    }
    function sendText(text) {
        if (String(text).trim() !== "")
            _run(["text", device?.id ?? "", String(text)]);
    }
    function sendFiles(paths) {
        const list = (paths || []).filter(p => String(p).startsWith("/"));
        if (list.length > 0)
            _run(["share", device?.id ?? ""].concat(list));
    }
    // Pick files with a file dialog (zenity / kdialog), then send them.
    function pickAndSend() {
        if (!device)
            return;
        picker.running = false;
        picker.running = true;
    }
    function lookAround() {
        Quickshell.execDetached(["sh", Paths.script("phone.sh"), "refresh"]);
        rescan.restart();
        check();
    }
    // Looks over the daemon, its port, the firewall and the route. Run when
    // a phone page opens and when asked, not on a clock.
    function check() {
        if (!Config.phone.enabled)
            return;
        checker.running = false;
        checker.running = true;
    }
    // again: stop the running daemon first (it holds no port, or hangs).
    function startDaemon(again) {
        if (!Config.phone.enabled)
            return;
        starter.running = false;
        starter.command = ["sh", Paths.script("phone.sh"), again ? "restart" : "start"];
        starter.running = true;
    }
    function copyFixCommand() {
        if (fixCommand !== "")
            Quickshell.execDetached(["wl-copy", "--", fixCommand]);
    }

    // KDE Connect announces changes on D-Bus (a device comes or goes, its
    // battery moves, the daemon starts), so the list is read when it says
    // something, not on a clock. Without gdbus the old poll comes back; while
    // a phone is connected a slow check catches anything missed.
    Process {
        id: monitor
        command: ["gdbus", "monitor", "--session", "--dest", "org.kde.kdeconnect"]
        stdout: SplitParser {
            onRead: {
                root.monitorFailed = false;
                settle.restart();
            }
        }
        onExited: root.monitorFailed = true
    }
    // Polls (below) while it is down, and starts it again with growing waits.
    KeepRunning {
        process: monitor
        wanted: Config.phone.enabled
        maxDelay: 300000
    }
    property bool monitorFailed: false
    Timer {
        id: settle
        interval: 1000
        onTriggered: root.refresh()
    }
    Timer {
        running: Config.phone.enabled && (root.monitorFailed || root.connected)
        interval: root.monitorFailed ? Math.max(10, Config.phone.intervalSeconds) * 1000 : 300000
        repeat: true
        onTriggered: root.refresh()
    }
    Connections {
        target: Config.phone
        function onEnabledChanged() {
            if (Config.phone.enabled && Config.phone.startDaemon)
                root.startDaemon();
            else
                root.refresh();
        }
    }
    Component.onCompleted: {
        if (Config.phone.enabled && Config.phone.startDaemon)
            startDaemon();
        else
            refresh();
    }
    Timer {
        id: rescan
        interval: 3000
        onTriggered: {
            root.refresh();
            if (root.health.known)
                root.check();
        }
    }

    Process {
        id: starter
        stdout: StdioCollector {
            onStreamFinished: {
                // A fresh daemon needs a moment before it answers and binds its port.
                if (text.trim() === "running")
                    root.refresh();
                else
                    rescan.restart();
            }
        }
    }
    Process {
        id: checker
        command: ["sh", Paths.script("phone.sh"), "check"]
        stdout: StdioCollector {
            onStreamFinished: root.health = P.parseCheck(text)
        }
    }

    Process {
        id: lister
        command: ["sh", Paths.script("phone.sh"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const r = P.parse(text);
                root.available = r.available;
                root.devices = r.devices;
            }
        }
        onExited: {
            if (root._listAgain) {
                root._listAgain = false;
                Qt.callLater(root.refresh);
            }
        }
    }
    Process {
        id: runner
        stderr: StdioCollector {
            onStreamFinished: root.lastError = text.trim()
        }
        onExited: code => {
            if (code !== 0)
                Quickshell.execDetached(["notify-send", "-a", "Phone", I18n.t("Could not reach the phone"), root.lastError]);
        }
    }
    Process {
        id: picker
        command: ["sh", "-c", "if command -v zenity >/dev/null; then zenity --file-selection --multiple --separator='\n'; elif command -v kdialog >/dev/null; then kdialog --getopenfilename ~ --multiple --separate-output; else exit 3; fi"]
        stdout: StdioCollector {
            onStreamFinished: root.sendFiles(text.split("\n").filter(l => l !== ""))
        }
        onExited: code => {
            if (code === 3)
                Quickshell.execDetached(["notify-send", "-a", "Phone", I18n.t("No file dialog"), "sudo pacman -S zenity"]);
        }
    }
}
