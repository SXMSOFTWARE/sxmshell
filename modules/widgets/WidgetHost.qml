pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services

// SxMwidgets host: one small layer surface per widget instance, on the
// screen it was put on (the first screen when that one is gone), so
// clicks everywhere else still reach the desktop. Edit mode adds a
// full-screen layer for moving and resizing (WidgetEditor).
Scope {
    Instantiator {
        model: Config.widgets.enabled ? Widgets.instances : []

        WidgetWindow {
            required property var modelData
            instance: modelData
        }
    }

    Variants {
        model: Config.widgets.enabled && Widgets.editing ? Quickshell.screens : []

        WidgetEditor {}
    }
}
