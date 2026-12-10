pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.core

// Event-driven clock: SystemClock only ticks at the precision we ask for.
Singleton {
    id: root

    readonly property date now: clock.date
    // Day and month names follow the UI language (I18n.locale).
    readonly property string time: clock.date.toLocaleString(I18n.locale, Config.bar.showSeconds ? Config.bar.timeFormat + ":ss" : Config.bar.timeFormat)
    readonly property string date: clock.date.toLocaleString(I18n.locale, Config.bar.dateFormat)

    function format(fmt) {
        return clock.date.toLocaleString(I18n.locale, fmt);
    }

    SystemClock {
        id: clock
        precision: Config.bar.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
