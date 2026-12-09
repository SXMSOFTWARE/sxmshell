import QtQuick
import Quickshell
import qs.config

// The notification peek. Loaded only while the cat is enabled.
Scope {
    Variants {
        model: Config.mascot.enabled ? [0] : []

        MascotPeek {
            required property int modelData
        }
    }
}
