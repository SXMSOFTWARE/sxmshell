pragma Singleton

import QtQuick
import Quickshell

// Maps the bar section ids used by layouts (layouts/*.json, layout.overrides.bar)
// to the QML files that implement them. Sections are loaded through a Loader
// by URL, so a broken or unsupported section only hides itself instead of
// taking the whole shell down.
//
// Adding a section: create modules/bar/sections/MySection.qml and add it here.
Singleton {
    readonly property var barSections: ({
            "launcher": "LauncherButton.qml",
            "workspaces": "Workspaces.qml",
            "activewindow": "ActiveWindow.qml",
            "clock": "Clock.qml",
            "system": "SystemResources.qml",
            "gpu": "Gpu.qml",
            "tray": "Tray.qml",
            "network": "Network.qml",
            "bluetooth": "Bluetooth.qml",
            "audio": "Audio.qml",
            "battery": "Battery.qml",
            "media": "Media.qml",
            "visualizer": "Visualizer.qml",
            "notifications": "Notifications.qml",
            "privacy": "Privacy.qml",
            "status": "Status.qml",
            "keyboard": "Keyboard.qml",
            "controlcenter": "ControlCenterButton.qml"
        })

    function barSection(id) {
        const file = barSections[id];
        if (!file) {
            console.warn("[sxmshell] unknown bar section:", id);
            return "";
        }
        return Qt.resolvedUrl("../modules/bar/sections/" + file);
    }
}
