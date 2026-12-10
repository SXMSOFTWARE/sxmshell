pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../core/Maintenance.js" as M

// Arch housekeeping, checked only when someone looks (Settings -> System,
// the updates window). Fixes open in a terminal, where sudo asks for the
// password, or (system.privileged = dialog) run through pkexec and the
// shell's polkit box. Either way the password goes to sudo or polkit, and
// the shell never keeps it.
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

    // A fix that asks nothing but the password. In dialog mode pkexec runs
    // it and the shell's polkit box asks; the list is checked again after.
    function privileged(cmd) {
        if (Config.system.privileged === "dialog") {
            if (fixer.running)
                return;
            fixer.command = ["pkexec", "sh", "-c", cmd];
            fixer.running = true;
        } else {
            terminal(cmd.split("&& ").map(c => "sudo " + c).join("&& "));
        }
    }

    function removeOrphans() {
        if (Config.system.privileged === "dialog")
            privileged("pacman -Rns --noconfirm $(pacman -Qdtq)");
        else
            terminal("sudo pacman -Rns $(pacman -Qdtq)");
    }
    // Keeps the last three versions of installed packages, drops every
    // version of uninstalled ones.
    function cleanCache() {
        privileged("paccache -r && paccache -ruk0");
    }
    function showFailed() {
        terminal("systemctl --failed; systemctl --user --failed; echo; journalctl -b -p err --no-pager | tail -n 40");
    }
    function mergePacnew() {
        terminal("sudo pacdiff");
    }

    Process {
        id: fixer
        onExited: root.check()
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
