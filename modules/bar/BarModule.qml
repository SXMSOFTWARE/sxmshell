import QtQuick
import Quickshell
import qs.config
import qs.core

// One bar per screen.
Scope {
    Variants {
        model: Config.bar.enabled && LayoutManager.has("topbar") ? Quickshell.screens : []

        Bar {}
    }
}
