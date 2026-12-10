import QtQuick
import Quickshell
import qs.config
import qs.core

// One bar per screen whose layout has one.
Scope {
    Variants {
        model: Config.bar.enabled ? Quickshell.screens.filter(s => LayoutManager.forScreen(s.name).has("topbar")) : []

        Bar {}
    }
}
