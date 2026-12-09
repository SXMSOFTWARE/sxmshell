pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../core/Maintenance.js" as M

// Arch housekeeping, checked only when someone looks (Settings -> System,
// the updates window). Fixes open in a terminal, where sudo asks for the
// password; the shell never sees it.
Singleton {
    id: root

    property var state: M.parse("")
    property bool checked: false
    property bool checking: false
    readonly property string summary: M.summary(state)

    function check() {
        if (probe.running)
            return;
        checking = true;
        probe.running = true;
    }

    function terminal(cmd) {
        Quickshell.execDetached([Config.launcher.terminal, "-e", "sh", "-c", cmd + "; echo; read -n1 -p 'Done. Press a key to close'"]);
    }

    function removeOrphans() {
        terminal("sudo pacman -Rns $(pacman -Qdtq)");
    }
    // Keeps the last three versions of installed packages, drops every
    // version of uninstalled ones.
    function cleanCache() {
        terminal("sudo paccache -r && sudo paccache -ruk0");
    }
    function showFailed() {
        terminal("systemctl --failed; systemctl --user --failed; echo; journalctl -b -p err --no-pager | tail -n 40");
    }
    function mergePacnew() {
        terminal("sudo pacdiff");
    }

    Process {
        id: probe
        command: ["sh", "-c", "echo '#orphans'; pacman -Qdtq 2>/dev/null\n" + "echo '#cache'; du -sh /var/cache/pacman/pkg 2>/dev/null\n" + "echo '#cacheclean'; command -v paccache >/dev/null && paccache -d --nocolor 2>/dev/null | tail -n 1\n" + "echo '#failed'; systemctl --failed --plain --no-legend 2>/dev/null\n" + "echo '#userfailed'; systemctl --user --failed --plain --no-legend 2>/dev/null\n" + "echo '#pacnew'; command -v pacdiff >/dev/null && pacdiff -o 2>/dev/null; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.state = M.parse(text);
                root.checked = true;
                root.checking = false;
            }
        }
        onRunningChanged: if (!running)
            Qt.callLater(() => root.checking = false)
    }
}
