import QtQuick
import Quickshell
import qs.config
import qs.core

// The frame layout's screen border, one per screen.
Scope {
    Variants {
        model: Quickshell.screens.filter(s => LayoutManager.forScreen(s.name).frame.enabled)

        ScreenFrame {}
    }
}
