pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.themes

// On-screen display state for volume / brightness changes. The Cat Island
// shows it; values that settle while the shell starts up are ignored.
Singleton {
    id: root

    // volume | brightness | ""
    property string kind: ""
    property real value: 0
    property bool muted: false
    property bool active: false
    property bool armed: false

    function show(k, v, m) {
        if (!armed)
            return;
        kind = k;
        value = v;
        muted = m;
        active = true;
        hide.restart();
    }

    Timer {
        running: true
        interval: 1000
        onTriggered: root.armed = true
    }

    Timer {
        id: hide
        interval: Theme.hold(1500)
        onTriggered: root.active = false
    }

    Connections {
        target: Audio
        function onVolumeChanged() {
            root.show("volume", Audio.volume, Audio.muted);
        }
        function onMutedChanged() {
            root.show("volume", Audio.volume, Audio.muted);
        }
    }

    Connections {
        target: Brightness
        function onValueChanged() {
            root.show("brightness", Brightness.value, false);
        }
    }
}
