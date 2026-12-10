pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.integrations

// Stay awake: no dimming, locking or sleeping while on. A systemd idle
// inhibitor, which hypridle and logind respect. Turned on by hand, or by
// itself while a window is fullscreen (Config.tools.autoCaffeine).
Singleton {
    id: root

    property bool manual: false
    readonly property bool fullscreen: Compositor.activeToplevel?.fullscreen ?? false
    // Set by game mode and the presentation profile.
    property bool held: false
    readonly property bool active: manual || held || (Config.tools.autoCaffeine && fullscreen)
    readonly property string reason: manual ? "manual" : held ? "profile" : active ? "fullscreen" : ""

    function toggle() {
        manual = !manual;
    }

    Process {
        running: root.active
        command: ["systemd-inhibit", "--what=idle:sleep", "--who=SxMshell", "--why=Stay awake", "--mode=block", "sleep", "infinity"]
    }
}
