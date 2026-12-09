import QtQuick
import Quickshell
import qs.config

// Dock on the primary screen, or on every screen (dock.screens = "all").
Scope {
    Variants {
        model: !Config.dock.enabled ? [] : Config.dock.screens === "all" ? Quickshell.screens : Quickshell.screens.slice(0, 1)

        Dock {}
    }
}
