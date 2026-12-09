pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Displays.js" as D

// Monitors on Hyprland. Changes go out with `hyprctl keyword monitor` and
// come back on their own after 15 s unless kept, so a mode the screen
// cannot show never strands you. save() writes sxmshell-monitors.conf.
Singleton {
    id: root

    // Working copy (what the page edits) and what is on screen now.
    property var monitors: []
    property var applied: []
    property bool loaded: false
    // Applied, waiting for keep() before `countdown` runs out.
    property bool confirming: false
    property int countdown: 0
    property string status: ""
    readonly property bool dirty: JSON.stringify(monitors.map(D.monitorLine)) !== JSON.stringify(applied.map(D.monitorLine))
    readonly property string configFile: Paths.home + "/.config/hypr/sxmshell-monitors.conf"

    function refresh() {
        reader.running = false;
        reader.running = true;
    }

    function set(name, key, value) {
        const next = monitors.map(m => {
            if (m.name !== name)
                return m;
            const c = Object.assign({}, m);
            c[key] = value;
            // A new mode may not allow the old scale.
            if (key === "mode" && D.scalesFor(value).indexOf(c.scale) < 0)
                c.scale = 1;
            return c;
        });
        // Never switch off the last screen.
        if (next.every(m => m.disabled))
            return;
        monitors = next;
    }

    function _run(lines) {
        apply_.command = ["sh", "-c", "for l; do hyprctl keyword monitor \"$l\" >/dev/null || exit 1; done", "sh"].concat(lines);
        apply_.running = true;
    }

    function apply() {
        if (!dirty || confirming)
            return;
        const before = applied.map(D.monitorLine);
        _previous = applied;
        _run(monitors.filter((m, i) => D.monitorLine(m) !== before[i]).map(D.monitorLine));
        applied = monitors;
        confirming = true;
        countdown = 15;
        tick.restart();
        status = "";
    }

    property var _previous: []

    function keep() {
        confirming = false;
        tick.stop();
        status = "Applied until Hyprland reloads. Save to keep it.";
    }

    function revert() {
        tick.stop();
        confirming = false;
        _run(_previous.map(D.monitorLine));
        applied = _previous;
        monitors = _previous;
        status = "Went back to the previous settings";
    }

    function save() {
        writer.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "sh", configFile, D.configText(applied)];
        writer.running = true;
    }

    Timer {
        id: tick
        interval: 1000
        repeat: true
        onTriggered: {
            root.countdown -= 1;
            if (root.countdown <= 0)
                root.revert();
        }
    }

    Process {
        id: reader
        command: ["hyprctl", "-j", "monitors", "all"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = D.parseMonitors(text);
                root.monitors = m;
                root.applied = m;
                root.loaded = true;
            }
        }
    }

    Process {
        id: apply_
        onExited: code => {
            if (code !== 0)
                root.status = "hyprctl refused a rule";
        }
    }

    Process {
        id: writer
        onExited: code => root.status = code === 0 ? "Saved to ~/.config/hypr/sxmshell-monitors.conf" : "Could not write " + root.configFile
    }
}
