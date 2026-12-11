pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.integrations
import "../core/Displays.js" as D

// Monitors on Hyprland. A classic config gets `hyprctl keyword monitor`; a Lua
// config (hyprland.lua) gets ~/.config/hypr/sxmshell-monitors.lua, which
// sxmshell.lua loads, and a reload. Either way a change comes back on its own
// after 15 s unless kept, so a mode the screen cannot show never strands you.
// The primary screen sits at 0x0, opens workspace 1 and is X11's primary.
Singleton {
    id: root

    // Working copy (what the page edits) and what is on screen now.
    property var monitors: []
    property var applied: []
    property string primary: ""
    property string appliedPrimary: ""
    property bool loaded: false
    // Applied, waiting for keep() before `countdown` runs out.
    property bool confirming: false
    property int countdown: 0
    property string status: ""
    readonly property bool lua: Compositor.luaConfig
    readonly property bool dirty: primary !== appliedPrimary || JSON.stringify(monitors.map(D.monitorLine)) !== JSON.stringify(applied.map(D.monitorLine))
    // The graphics driver did not load (a screen is "Unknown-1"): nothing
    // is applied or saved, so the real screens' settings stay.
    readonly property bool noDriver: D.noDriver(monitors)
    readonly property string configFile: Paths.configHome + "/hypr/sxmshell-monitors.conf"
    readonly property string luaFile: Paths.configHome + "/hypr/sxmshell-monitors.lua"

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

    // Dragged on the map and dropped at (x, y) logical pixels: snapped against
    // the nearest screen, then the primary screen goes back to 0x0.
    function moveTo(name, x, y) {
        const p = D.snap(monitors, name, x, y);
        monitors = D.normalize(monitors.map(m => m.name === name ? Object.assign({}, m, { x: p.x, y: p.y, position: "" }) : m), primary);
    }

    function setPrimary(name) {
        if (!monitors.some(m => m.name === name && !m.disabled))
            return;
        primary = name;
        monitors = D.normalize(monitors, name);
    }

    function _changed(lines) {
        const before = applied.map(D.monitorLine);
        return monitors.filter((m, i) => D.monitorLine(m) !== before[i]).map(D.monitorLine).concat(lines || []);
    }

    function _primaryRules(name) {
        if (!D.goodName(name))
            return [];
        return ["workspace 1,monitor:" + name + ",default:true"];
    }

    // A Lua config: the file Hyprland reads. While a change is on trial the
    // file before it waits next to it as .revert (empty: there was none);
    // Keep drops it, going back restores it, and scripts/start.sh restores
    // it too when the shell stopped before either, so a mode the screen
    // cannot show never stays after a crash or a reboot.
    function _send(list, prim, changedLines, step) {
        if (lua) {
            apply_.command = ["sh", "-c", "f=$1; mkdir -p \"${f%/*}\" || exit 1; if [ \"$4\" = trial ] && [ ! -e \"$f.revert\" ]; then if [ -e \"$f\" ]; then cp -f \"$f\" \"$f.revert\"; else : > \"$f.revert\"; fi; fi; printf '%s' \"$2\" > \"$f\" && hyprctl reload >/dev/null || exit 1; [ \"$4\" = back ] && rm -f \"$f.revert\"; [ -n \"$3\" ] && command -v xrandr >/dev/null && xrandr --output \"$3\" --primary; exit 0", "sh", luaFile, D.luaText(list, prim), D.goodName(prim) ? prim : "", step || ""];
        } else {
            const rules = _primaryRules(prim).map(r => "workspace|" + r);
            apply_.command = ["sh", "-c", "p=$1; shift; for l; do case $l in workspace\\|*) hyprctl keyword workspace \"${l#workspace|}\" >/dev/null || exit 1 ;; *) hyprctl keyword monitor \"$l\" >/dev/null || exit 1 ;; esac; done; [ -n \"$p\" ] && command -v xrandr >/dev/null && xrandr --output \"$p\" --primary; exit 0", "sh", D.goodName(prim) ? prim : ""].concat(changedLines).concat(rules);
        }
        apply_.running = true;
    }

    function apply() {
        if (!dirty || confirming || noDriver)
            return;
        _previous = applied;
        _previousPrimary = appliedPrimary;
        _send(monitors, primary, _changed(), "trial");
        applied = monitors;
        appliedPrimary = primary;
        confirming = true;
        countdown = 15;
        tick.restart();
        status = "";
    }

    property var _previous: []
    property string _previousPrimary: ""

    function keep() {
        confirming = false;
        tick.stop();
        if (lua) {
            settle.command = ["rm", "-f", luaFile + ".revert"];
            settle.running = true;
        }
        Config.displays.primary = appliedPrimary;
        status = lua ? "Kept in ~/.config/hypr/sxmshell-monitors.lua" : "Applied until Hyprland reloads. Save to keep it.";
    }

    function revert() {
        tick.stop();
        confirming = false;
        _send(_previous, _previousPrimary, _previous.map(D.monitorLine), "back");
        applied = _previous;
        monitors = _previous;
        appliedPrimary = _previousPrimary;
        primary = _previousPrimary;
        status = "Went back to the previous settings";
    }

    function save() {
        if (noDriver)
            return;
        Config.displays.primary = appliedPrimary;
        const file = lua ? luaFile : configFile;
        writer.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "sh", file, lua ? D.luaText(applied, appliedPrimary) : D.configText(applied, appliedPrimary)];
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
                const p = m.some(x => x.name === Config.displays.primary) ? Config.displays.primary : "";
                root.monitors = m;
                root.applied = m;
                root.primary = p;
                root.appliedPrimary = p;
                root.loaded = true;
            }
        }
    }

    Process {
        id: apply_
        onExited: code => {
            if (code !== 0)
                root.status = "Hyprland refused a rule";
        }
    }

    Process {
        id: settle
    }

    Process {
        id: writer
        onExited: code => root.status = code === 0 ? "Saved to " + (root.lua ? "~/.config/hypr/sxmshell-monitors.lua" : "~/.config/hypr/sxmshell-monitors.conf") : "Could not write " + (root.lua ? root.luaFile : root.configFile)
    }

    // A screen plugged in or out: read the list again, unless changes made
    // here are still waiting to be applied or confirmed.
    Connections {
        target: Compositor
        function onMonitorsChanged() {
            if (root.loaded && !root.dirty && !root.confirming)
                root.refresh();
        }
    }
}
