pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.integrations
import "../core/HyprExtras.js" as HX

// Settings -> Windows and Accessibility, kept in step with Hyprland:
// touchpad gestures, window rules and the magnifier. A Lua config gets
// ~/.config/hypr/sxmshell-extras.lua and a reload; a classic config gets
// hyprctl keywords (again at every start).
Singleton {
    id: root

    readonly property string luaFile: Paths.configHome + "/hypr/sxmshell-extras.lua"
    readonly property bool ready: Config.ready && Compositor.isHyprland && Compositor.probed
    readonly property real zoom: HX.cleanZoom(Config.accessibility.zoom)
    readonly property var extras: ({
            gestures: Config.gestures.enabled ? Config.gestures.list : [],
            rules: Config.windowRules.list,
            zoom: zoom
        })
    // App ids of the open windows, for Settings -> Windows -> Window rules.
    property var openApps: []

    function start() {
        if (ready)
            write.restart();
    }
    function zoomIn() {
        Config.accessibility.zoom = HX.cleanZoom(zoom + Math.max(0.1, Config.accessibility.zoomStep));
    }
    function zoomOut() {
        Config.accessibility.zoom = HX.cleanZoom(zoom - Math.max(0.1, Config.accessibility.zoomStep));
    }
    function zoomReset() {
        Config.accessibility.zoom = 1;
    }
    function readOpenApps() {
        apps.running = false;
        apps.running = true;
    }

    onReadyChanged: start()
    // A classic config loses keywords on every reload; a Lua config reads
    // our file again by itself.
    Connections {
        target: Compositor
        function onConfigReloaded() {
            if (!Compositor.luaConfig)
                root.start();
        }
    }
    readonly property string _key: JSON.stringify(extras)
    on_KeyChanged: start()

    Timer {
        id: write
        // Zoom steps come quickly one after another.
        interval: 250
        onTriggered: Compositor.applyConfig("extras", root.luaFile, HX.luaData(root.extras), HX.confBatch(root.extras))
    }
    Process {
        id: apps
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: root.openApps = HX.openApps(text)
        }
    }
}
