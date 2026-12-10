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
    // Keyed by instance id: Variants keeps a window whose id is still
    // there, so moving or changing one widget does not rebuild the rest
    // (and a note being typed keeps its focus).
    Variants {
        model: Config.widgets.enabled ? Widgets.instances.map(i => i.id) : []

        WidgetWindow {
            required property string modelData
            instance: Widgets.instances.find(i => i.id === modelData) ?? ({ id: modelData, widget: "", screen: "", x: 0, y: 0, width: 80, height: 80, settings: {} })
        }
    }

    Variants {
        model: Config.widgets.enabled && Widgets.editing ? Quickshell.screens : []

        WidgetEditor {}
    }

    WidgetCustomize {}
}
