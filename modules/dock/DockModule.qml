import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.integrations

// Dock on the primary screen (Settings -> Displays), or on every screen (dock.screens = "all").
Scope {
    Variants {
        model: !Config.dock.enabled ? [] : (Config.dock.screens === "all" ? Quickshell.screens : (Compositor.primaryScreen ? [Compositor.primaryScreen] : [])).filter(s => LayoutManager.forScreen(s.name).has("dock"))

        Dock {}
    }
}
