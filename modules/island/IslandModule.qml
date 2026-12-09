import QtQuick
import Quickshell
import qs.core

// Cat Island on every screen that has the top bar, when the layout has one.
Scope {
    Variants {
        model: LayoutManager.has("island") && LayoutManager.has("topbar") ? Quickshell.screens : []

        CatIsland {}
    }
}
