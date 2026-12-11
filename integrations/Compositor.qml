pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import Quickshell.Io
import Quickshell.Wayland
import "../core/Hypr.js" as Hypr
import "../core/Overview.js" as OV
import "../core/HyprWrite.js" as HW

// Compositor abstraction. Modules talk to this singleton instead of a specific
// compositor so another backend (niri, sway, ...) can be added later by
// extending the functions below. See ARCHITECTURE.md -> "Compositor backends".
//
// Window lists come from the wlr-foreign-toplevel protocol (ToplevelManager)
// which every major wlroots-style compositor supports. Workspaces are
// compositor-specific; Hyprland is the first backend.
Singleton {
    id: root

    readonly property bool isHyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "") !== ""
    readonly property string name: isHyprland ? "hyprland" : "generic"
    // Hyprland with a Lua config (hyprland.lua) takes Lua in dispatch and has
    // no "keyword" request; see core/Hypr.js.
    property bool luaConfig: false
    // True once the probe below has answered.
    property bool probed: false

    // Hyprland read its config again (a saved hyprland.conf, `hyprctl
    // reload`): settings pushed as keywords are gone and must be sent again.
    signal configReloaded
    // A screen was plugged in or out (after it settled).
    signal monitorsChanged

    Connections {
        target: root.isHyprland ? Hyprland : null
        function onRawEvent(event) {
            const n = event.name;
            if (n === "configreloaded")
                root.configReloaded();
            else if (n === "monitoradded" || n === "monitoraddedv2" || n === "monitorremoved" || n === "monitorremovedv2")
                monitorSettle.restart();
        }
    }
    Timer {
        id: monitorSettle
        interval: 1500
        onTriggered: root.monitorsChanged()
    }

    // Everything the shell writes into Hyprland (theme, keys, extras) goes
    // through one queue: jobs that come close together are written at once
    // and Hyprland reloads once, only when a file really changed. `key`
    // names the job (a newer one with the same key replaces it); `file` and
    // `lua` are for a Lua config, `batch` (hyprctl keywords) for a classic
    // one; `done(exitCode)` is called when it ran.
    property var _hyprJobs: []
    property var _hyprRunning: []
    function applyConfig(key, file, lua, batch, done) {
        _hyprJobs = HW.enqueue(_hyprJobs, {
            key: key,
            file: file,
            lua: lua,
            batch: batch,
            done: done
        });
        hyprFlush.restart();
    }
    Timer {
        id: hyprFlush
        interval: 80
        onTriggered: {
            // One write at a time; what came meanwhile goes next.
            if (hyprApply.running)
                return hyprFlush.restart();
            const jobs = root._hyprJobs;
            root._hyprJobs = [];
            const cmd = HW.command(jobs, root.luaConfig);
            if (cmd.length === 0) {
                for (const j of jobs)
                    if (j.done)
                        j.done(0);
                return;
            }
            root._hyprRunning = jobs;
            hyprApply.command = cmd;
            hyprApply.running = true;
        }
    }
    Process {
        id: hyprApply
        onExited: code => {
            const jobs = root._hyprRunning;
            root._hyprRunning = [];
            for (const j of jobs)
                if (j.done)
                    j.done(code);
        }
    }

    Process {
        running: root.isHyprland
        command: ["sh", "-c", "test -f \"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua\" && echo lua || echo conf"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.luaConfig = Hypr.isLuaProbe(text);
                root.probed = true;
            }
        }
    }

    function dispatch(cmd) {
        const text = Hypr.dispatchText(cmd, luaConfig);
        if (text !== "")
            Hyprland.dispatch(text);
        else
            console.warn("Compositor: cannot send to Hyprland:", cmd);
    }

    // --- Workspaces ----------------------------------------------------
    readonly property var workspaces: isHyprland ? Hyprland.workspaces.values : []
    readonly property int activeWorkspace: isHyprland ? (Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1) : 1

    function workspacesOn(screen) {
        if (!isHyprland || !screen)
            return workspaces;
        return workspaces.filter(w => w.monitor?.name === screen.name);
    }

    function activeWorkspaceOn(screen) {
        if (!isHyprland || !screen)
            return activeWorkspace;
        const mon = Hyprland.monitorFor(screen);
        return mon?.activeWorkspace?.id ?? activeWorkspace;
    }

    function switchWorkspace(id) {
        if (isHyprland)
            root.dispatch("workspace " + id);
    }

    // Overview drag and drop: the window goes, the view stays (classic
    // config; a Lua config focuses it first, see Hypr.moveWindow).
    function moveWindowTo(address, workspace) {
        if (!isHyprland)
            return;
        for (const t of Hypr.moveWindow(address, workspace, luaConfig))
            Hyprland.dispatch(t);
    }

    // Super+N: the first unused workspace (no limit unless workspaces.limit
    // is set). Returns its number, or -1 when all are in use.
    function newWorkspace() {
        if (!isHyprland)
            return -1;
        const id = OV.firstEmpty(workspaces.map(w => w.id), Math.max(0, Config.workspaces.limit));
        if (id > 0)
            switchWorkspace(id);
        else
            Quickshell.execDetached(["notify-send", "-a", "Workspaces", "-u", "low", "Workspaces", "All " + Config.workspaces.limit + " workspaces are in use"]);
        return id;
    }

    function focusWindow(address) {
        if (isHyprland && /^0x[0-9a-f]+$/i.test(address))
            root.dispatch("focuswindow address:" + address);
    }

    function closeWindow(address) {
        if (isHyprland && /^0x[0-9a-f]+$/i.test(address))
            root.dispatch("closewindow address:" + address);
    }

    function cycleWorkspace(delta) {
        if (isHyprland)
            root.dispatch("workspace " + (delta > 0 ? "r+1" : "r-1"));
    }

    // --- Windows -------------------------------------------------------
    readonly property var toplevels: ToplevelManager.toplevels.values
    readonly property var activeToplevel: ToplevelManager.activeToplevel
    readonly property string activeTitle: activeToplevel?.title ?? ""
    readonly property string activeAppId: activeToplevel?.appId ?? ""

    // --- Screens -------------------------------------------------------
    readonly property var focusedScreen: {
        if (isHyprland) {
            const mon = Hyprland.focusedMonitor;
            const match = Quickshell.screens.find(s => s.name === mon?.name);
            if (match)
                return match;
        }
        return primaryScreen;
    }
    // Settings -> Displays -> Primary screen, else the first one.
    readonly property var primaryScreen: Quickshell.screens.find(s => s.name === Config.displays.primary) ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    // --- Session -------------------------------------------------------
    function logout() {
        if (isHyprland)
            root.dispatch("exit");
        else
            Quickshell.execDetached(["loginctl", "terminate-session", Quickshell.env("XDG_SESSION_ID") || ""]);
    }

    // Applies blur settings to Hyprland (decoration:blur:*). Optional: most
    // users keep blur in hyprland.conf, see INSTALL.md.
    // vibrancy and noise are optional (the glass material sets them;
    // without them Hyprland's defaults are put back).
    function applyBlur(enabled, size, passes, vibrancy, noise) {
        if (!isHyprland || luaConfig)
            return;
        const v = vibrancy ?? 0.1696, n = noise ?? 0.0117;
        Quickshell.execDetached(["hyprctl", "--batch", `keyword decoration:blur:enabled ${enabled ? 1 : 0} ; keyword decoration:blur:size ${size} ; keyword decoration:blur:passes ${passes} ; keyword decoration:blur:vibrancy ${v} ; keyword decoration:blur:noise ${n}`]);
    }
}
