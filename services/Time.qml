pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Event-driven clock: SystemClock only ticks at the precision we ask for.
Singleton {
    id: root

    readonly property date now: clock.date
    readonly property string time: Qt.formatDateTime(clock.date, Config.bar.showSeconds ? Config.bar.timeFormat + ":ss" : Config.bar.timeFormat)
    readonly property string date: Qt.formatDateTime(clock.date, Config.bar.dateFormat)

    function format(fmt) {
        return Qt.formatDateTime(clock.date, fmt);
    }

    SystemClock {
        id: clock
        precision: Config.bar.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
