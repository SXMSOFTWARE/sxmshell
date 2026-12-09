import QtQuick
import Quickshell

// Preview stand-in for ext-session-lock-v1: while locked, one surface on the
// stub screen. `secure` follows `locked` immediately.
QtObject {
    id: root

    property bool locked: false
    readonly property bool secure: locked
    default property Component surface
    property var _instance: null

    onLockedChanged: {
        if (locked && surface && !_instance)
            _instance = surface.createObject(root, { screen: Quickshell.screens[0] });
        else if (!locked && _instance) {
            _instance.destroy();
            _instance = null;
        }
    }
}
