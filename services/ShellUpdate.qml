pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/SelfUpdate.js" as SU

// The shell's own updates from its git checkout: looked for every few
// hours (Settings -> About) and, with Config.shellUpdates.auto, installed
// by themselves (fast-forward only, from the project's own repository
// only), then the shell reloads. Without it, or from another address, one
// click in Settings installs them. A change that is not signed by a key in
// ~/.config/sxmshell/allowed_signers (when that file is there) never
// installs (scripts/self-update.sh, SECURITY.md).
Singleton {
    id: root

    property var result: SU.parse("behind 0")
    readonly property string state: SU.state(result)
    readonly property bool available: state === "available"
    property bool checking: false
    property bool applying: false
    property real checkedAt: 0
    property string applied: ""
    property bool _told: false
    property bool _toldUnsigned: false

    // Called at login: the timers below then look for updates.
    function start() {
        started = true;
    }
    property bool started: false

    function check() {
        if (checking || applying)
            return;
        checking = true;
        checker.running = true;
    }
    function apply() {
        if (!available || applying)
            return;
        applying = true;
        applier.running = true;
    }

    Timer {
        running: root.started && Config.ready && Config.shellUpdates.check
        interval: Math.max(1, Config.shellUpdates.intervalHours) * 3600000
        repeat: true
        onTriggered: root.check()
    }
    // A while after login, not during it.
    Timer {
        running: root.started && Config.ready && Config.shellUpdates.check
        interval: 90000
        onTriggered: root.check()
    }

    Timer {
        id: reloader
        interval: 1500
        onTriggered: Quickshell.reload(false)
    }

    Process {
        id: checker
        command: ["sh", Paths.script("self-update.sh"), "check"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.result = SU.parse(text);
                root.checkedAt = Date.now();
                root.checking = false;
                if (SU.autoApply(root.result, Config.shellUpdates.auto)) {
                    root.apply();
                } else if (root.state === "unsigned" && !root._toldUnsigned) {
                    root._toldUnsigned = true;
                    Quickshell.execDetached(["notify-send", "-a", "SxMshell", "-u", "critical", "-i", "dialog-warning", I18n.t("SxMshell update not installed"), I18n.t("A new change is not signed by a key you trust. Settings → About")]);
                } else if (root.available && !root._told) {
                    root._told = true;
                    Quickshell.execDetached(["notify-send", "-a", "SxMshell", "-i", "system-software-update", I18n.t("SxMshell update available"), I18n.t("%1 changes. Settings → About → Update", [root.result.behind])]);
                }
            }
        }
        onExited: root.checking = false
    }
    Process {
        id: applier
        command: ["sh", Paths.script("self-update.sh"), "apply"]
        stdout: StdioCollector {
            onStreamFinished: {
                const r = SU.parse(text);
                root.applying = false;
                if (r.ok) {
                    const log = root.result.log;
                    root.applied = r.updated;
                    root.result = SU.parse("behind 0");
                    Quickshell.execDetached(["notify-send", "-a", "SxMshell", "-i", "system-software-update", I18n.t("SxMshell updated"), SU.appliedBody(r.updated, log)]);
                    // Changed QML is reloaded as it lands; this makes sure
                    // the whole shell runs the new version together.
                    reloader.start();
                } else {
                    root.result = r;
                }
            }
        }
        onExited: root.applying = false
    }
}
