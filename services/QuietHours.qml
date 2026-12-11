pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "../core/QuietHours.js" as Q

// Quiet hours: Silent turns on when the window starts and back off when it
// ends, every day. Only the edges act, so switching Silent by hand in
// between is left alone, and Silent that was already on before the window
// stays on after it. Follows the minute clock (no timer of its own), so a
// suspend across an edge is caught up on the next minute after resume.
Singleton {
    id: root

    readonly property bool enabled: Config.notifications.quietHours.enabled
    readonly property int from: Q.parse(Config.notifications.quietHours.from)
    readonly property int to: Q.parse(Config.notifications.quietHours.to)
    readonly property bool valid: from >= 0 && to >= 0 && from !== to
    property bool inside: false
    // Whether Silent was ours to turn off at the end.
    property bool _turnedOn: false

    function minutesNow() {
        const d = clock.date;
        return d.getHours() * 60 + d.getMinutes();
    }

    function check() {
        const now = enabled && valid && Q.inside(minutesNow(), from, to);
        const what = Q.step(inside, now);
        inside = now;
        if (what === "on") {
            _turnedOn = !Config.notifications.dnd;
            Config.notifications.dnd = true;
        } else if (what === "off") {
            // A focus session running past the end keeps Silent until it ends.
            if (_turnedOn && !Focus.active)
                Config.notifications.dnd = false;
            _turnedOn = false;
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: root.check()
    }

    onEnabledChanged: check()
    onFromChanged: check()
    onToChanged: check()
    Component.onCompleted: Qt.callLater(check)
}
