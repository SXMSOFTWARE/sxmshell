import QtQuick
import Quickshell
import qs.config
import qs.core

// Cat Island on every screen that has the top bar, when the layout has one.
// It sits in the top bar's gap, so it follows the bar: off or at the bottom
// means no island.
Scope {
    Variants {
        model: Config.bar.enabled && Config.bar.position === "top" && LayoutManager.has("island") && LayoutManager.has("topbar") ? Quickshell.screens : []

        CatIsland {}
    }
}
