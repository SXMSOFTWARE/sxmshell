pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "../core/Focus.js" as F

// Focus sessions: Silent for a set time, then back to how it was, with a
// notice that the session is over. Critical notifications still show.
Singleton {
    id: root

    property bool active: false
    property real endsAt: 0
    property int remaining: 0
    readonly property string label: F.format(remaining)
    // Silent as it was before the session.
    property bool _silentBefore: false

    function start(minutes) {
        if (!active)
            _silentBefore = Config.notifications.dnd;
        endsAt = Date.now() + F.clampMinutes(minutes ?? Config.focus.minutes) * 60000;
        active = true;
        Config.notifications.dnd = true;
        _tick();
        tick.restart();
    }

    function stop() {
        if (!active)
            return;
        active = false;
        tick.stop();
        remaining = 0;
        Config.notifications.dnd = _silentBefore;
    }

    function toggle() {
        if (active)
            stop();
        else
            start();
    }

    function _tick() {
        remaining = F.remaining(endsAt, Date.now());
        if (remaining > 0)
            return;
        stop();
        Quickshell.execDetached(["notify-send", "-a", "Focus", "-i", "timer", "Focus session over", "Notifications are back on."]);
    }

    Timer {
        id: tick
        interval: 1000
        repeat: true
        onTriggered: root._tick()
    }
}
