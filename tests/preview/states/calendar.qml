import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Clicking the clock opens the calendar: today marked once, and with a
// place set the weather line fills in from open-meteo (stubbed curl).
QtObject {
    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 1600

    property Timer check: Timer {
        interval: 1400
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-calendar");
            if (!w)
                return console.warn("no calendar window");
            if (!w.open)
                console.warn("calendar not open");
            if (!w.showingToday)
                console.warn("calendar should open on the current month", w.year, w.month, w.todayIso);
            if (w.cells.length !== 42)
                console.warn("expected 42 cells, got", w.cells.length);
            if (w.cells.filter(c => c.today).length !== 1)
                console.warn("today should be marked exactly once");
            if (!Weather.ready)
                console.warn("weather not ready:", Weather.error, Weather.loading);
            else if (Weather.place !== "Istanbul" || Weather.now.temp !== 7 || Weather.now.days.length !== 4)
                console.warn("unexpected weather", Weather.place, JSON.stringify(Weather.now));
        }
    }

    function run() {
        Config.weather.location = "Istanbul";
        ShellState.toggleCalendar();
    }
}
