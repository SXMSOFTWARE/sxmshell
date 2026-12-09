import QtQuick
import Quickshell
import qs.config

// One bar per screen.
Scope {
    Variants {
        model: Config.bar.enabled ? Quickshell.screens : []

        Bar {}
    }
}
