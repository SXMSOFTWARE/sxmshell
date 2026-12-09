import QtQuick
import Quickshell

// Preview stand-in for ext-session-lock-v1: while locked, one surface on the
// stub screen. Like the real one, `secure` comes a moment after `locked`,
// and a refused lock (StubDesktop.refuseLock) flips `locked` back to false.
QtObject {
    id: root

    property bool locked: false
    readonly property bool secure: _secure
    property bool _secure: false
    default property Component surface
    property var _instance: null
    property Timer _confirm: Timer {
        interval: 200
        onTriggered: {
            if (!root.locked)
                return;
            if (StubDesktop.refuseLock)
                root.locked = false;
            else
                root._secure = true;
        }
    }

    onLockedChanged: {
        if (!locked)
            _secure = false;
        else
            _confirm.restart();
        if (locked && surface && !_instance)
            _instance = surface.createObject(root, { screen: Quickshell.screens[0] });
        else if (!locked && _instance) {
            _instance.destroy();
            _instance = null;
        }
    }
}
