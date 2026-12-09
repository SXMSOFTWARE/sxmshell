import QtQuick
import Quickshell
import qs.config
import qs.core

// The frame layout's screen border, one per screen.
Scope {
    Variants {
        model: LayoutManager.frame.enabled ? Quickshell.screens : []

        ScreenFrame {}
    }
}
