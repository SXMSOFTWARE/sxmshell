pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.themes
import "../core/Tools.js" as T

// Pick a colour anywhere on screen (hyprpicker): its hex goes to the
// clipboard and to the recent colours (Config.tools.colors).
Singleton {
    id: root

    property string last: ""
    readonly property var recent: Config.tools.colors ?? []

    function pick() {
        if (proc.running)
            return;
        ShellState.closeAll();
        ShellState.screenshotOpen = false;
        settle.restart();
    }
    function copy(color) {
        Quickshell.execDetached(["wl-copy", color]);
        last = color;
    }

    Timer {
        id: settle
        interval: Theme.anim.medium + 120
        onTriggered: proc.running = true
    }

    Process {
        id: proc
        command: ["hyprpicker", "-f", "hex"]
        stdout: StdioCollector {
            id: out
        }
        onExited: code => {
            if (code === 127) {
                Quickshell.execDetached(["notify-send", "-a", "Colour picker", I18n.t("Cannot pick colours"), I18n.t("hyprpicker is not installed") + " (sudo pacman -S hyprpicker)"]);
                return;
            }
            const c = T.parseColor(out.text);
            if (c === "")
                return;
            root.copy(c);
            Config.tools.colors = T.pushColor(root.recent, c);
            Quickshell.execDetached(["notify-send", "-a", "Colour picker", "-u", "low", I18n.t("Colour copied"), c]);
        }
    }
}
