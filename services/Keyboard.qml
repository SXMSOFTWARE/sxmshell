pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.integrations
import "../core/Keyboard.js" as K

// The keyboard layout (Hyprland's input:kb_layout, e.g. "tr,us"): which one
// is active, for the bar, and next() to switch.
Singleton {
    id: root

    property var layouts: []
    property string active: ""
    property string keyboard: ""
    readonly property string code: K.short(active, layouts)
    // Only worth showing with more than one layout.
    readonly property bool switchable: layouts.length > 1

    function refresh() {
        if (!Compositor.isHyprland)
            return;
        probe.running = false;
        probe.running = true;
    }
    function next() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]);
        later.restart();
    }

    Timer {
        id: later
        interval: 150
        onTriggered: root.refresh()
    }

    Process {
        id: probe
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const k = K.parse(text);
                root.layouts = k.layouts;
                root.active = k.active;
                root.keyboard = k.keyboard;
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout")
                root.active = K.fromEvent(event.data).active;
            else if (event.name === "configreloaded")
                root.refresh();
        }
    }

    Component.onCompleted: refresh()
}
