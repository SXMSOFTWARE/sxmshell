pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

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
            Hyprland.dispatch("workspace " + id);
    }

    function focusWindow(address) {
        if (isHyprland && /^0x[0-9a-f]+$/i.test(address))
            Hyprland.dispatch("focuswindow address:" + address);
    }

    function cycleWorkspace(delta) {
        if (isHyprland)
            Hyprland.dispatch("workspace " + (delta > 0 ? "e+1" : "e-1"));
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
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }

    // --- Session -------------------------------------------------------
    function logout() {
        if (isHyprland)
            Hyprland.dispatch("exit");
        else
            Quickshell.execDetached(["loginctl", "terminate-session", Quickshell.env("XDG_SESSION_ID") || ""]);
    }

    // Applies blur settings to Hyprland (decoration:blur:*). Optional: most
    // users keep blur in hyprland.conf, see INSTALL.md.
    // vibrancy and noise are optional (the glass material sets them;
    // without them Hyprland's defaults are put back).
    function applyBlur(enabled, size, passes, vibrancy, noise) {
        if (!isHyprland)
            return;
        const v = vibrancy ?? 0.1696, n = noise ?? 0.0117;
        Quickshell.execDetached(["hyprctl", "--batch", `keyword decoration:blur:enabled ${enabled ? 1 : 0} ; keyword decoration:blur:size ${size} ; keyword decoration:blur:passes ${passes} ; keyword decoration:blur:vibrancy ${v} ; keyword decoration:blur:noise ${n}`]);
    }
}
