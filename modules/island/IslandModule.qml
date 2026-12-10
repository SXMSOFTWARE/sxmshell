import QtQuick
import Quickshell
import qs.config
import qs.core

// Cat Island on every screen that has the top bar, when the layout has one.
// It sits in the top bar's gap, so it follows the bar: off or at the bottom
// means no island.
Scope {
    Variants {
        model: Quickshell.screens.filter(s => LayoutManager.forScreen(s.name).islandShown)

        CatIsland {}
    }
}
