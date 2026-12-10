pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../core/Arch.js" as Arch

// Pending updates from `checkupdates` (pacman-contrib, uses a temporary
// database so the real one is never half-synced) plus the AUR helper's
// `-Qua`. `count` is -1 until the first check finishes.
Singleton {
    id: root

    property var list: []
    property int count: -1
    property bool checking: false
    property bool failed: false
    property date checkedAt
    readonly property string label: failed ? "check failed" : Arch.updatesLabel(count)
    readonly property string aurHelper: {
        const h = Config.system.updates.aurHelper;
        return h === "auto" ? detectedHelper : h === "none" ? "" : h;
    }
    property string detectedHelper: ""

    property bool _waitForHelper: false

    // Arch news since the last `pacman -Syu` (newest first), and when that was.
    property var news: []
    property real lastUpgradeAt: 0
    readonly property bool interventionNews: news.some(n => n.intervention)
    readonly property var rebootNeededBy: list.filter(u => !u.ignored && Arch.needsReboot(u.name)).map(u => u.name)

    function check() {
        if (!Config.system.updates.enabled || probe.running)
            return;
        // The first check waits for paru / yay detection, or it would miss
        // AUR updates until the next interval.
        if (helperProbe.running) {
            _waitForHelper = true;
            return;
        }
        checking = true;
        probe.running = true;
        if (Config.system.updates.news) {
            newsProbe.running = false;
            newsProbe.running = true;
        }
    }

    function openNews(item) {
        if (item && /^https:\/\/archlinux\.org\//.test(item.link))
            Quickshell.execDetached(["xdg-open", item.link]);
    }

    // Opens a terminal with the system upgrade; the user types their
    // password there (sudo), the shell never sees it.
    // The shell waits for the terminal and checks again when it closes;
    // until then the old list stayed until the next interval.
    function upgrade() {
        if (upgrader.running)
            return;
        const cmd = Arch.upgradeCommand(aurHelper, Config.tools.snapshotBeforeUpdate);
        // bash: dash's read has no -n, and the window closed at once.
        upgrader.command = [Config.launcher.terminal, "-e", "bash", "-c", cmd + "; echo; read -n1 -p 'Done. Press a key to close'"];
        upgrader.running = true;
    }

    Process {
        id: upgrader
        onRunningChanged: if (!running)
            Qt.callLater(root.check)
    }

    Timer {
        interval: Math.max(5, Config.system.updates.intervalMinutes) * 60 * 1000
        running: Config.system.updates.enabled
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }

    Process {
        id: helperProbe
        running: true
        command: ["sh", "-c", "command -v paru || command -v yay"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split("/").pop();
                root.detectedHelper = p === "paru" || p === "yay" ? p : "";
            }
        }
        onRunningChanged: if (!running && root._waitForHelper) {
            root._waitForHelper = false;
            Qt.callLater(root.check);
        }
    }

    Process {
        id: probe
        command: ["sh", "-c", "checkupdates 2>/dev/null; s=$?; " + (root.aurHelper !== "" ? "echo '#aur'; " + root.aurHelper + " -Qua 2>/dev/null; " : "") + "[ $s -eq 0 ] || [ $s -eq 2 ] || exit 1"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = Arch.parseUpdates(text);
                root.count = root.list.filter(u => !u.ignored).length;
            }
        }
        onExited: code => {
            root.checking = false;
            root.failed = code !== 0;
            root.checkedAt = new Date();
        }
    }

    // The news feed and the last upgrade line of pacman.log, split by \x1e.
    Process {
        id: newsProbe
        command: ["sh", "-c", "curl -sf --max-time 10 https://archlinux.org/feeds/news/; printf '\\036'; grep 'starting full system upgrade' /var/log/pacman.log 2>/dev/null | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\x1e");
                root.lastUpgradeAt = Arch.lastUpgrade(parts[1] || "");
                root.news = Arch.unreadNews(Arch.parseNews(parts[0]), root.lastUpgradeAt).slice(0, 5);
            }
        }
    }
}
