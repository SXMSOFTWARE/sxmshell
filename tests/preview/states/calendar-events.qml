import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../../core/Events.js" as EV

// Calendar events from .ics: a call in 40 minutes and a daily standup show
// as dots and in today's list; a two-day trip dots two days; the island's
// next event is the call. Clicking a day lists that day. Ends on today.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1400
    property int finishAt: 1800

    function stamp(t) {
        const d = new Date(t);
        const p = n => (n < 10 ? "0" : "") + n;
        return d.getFullYear() + p(d.getMonth() + 1) + p(d.getDate()) + "T" + p(d.getHours()) + p(d.getMinutes()) + "00";
    }
    function day(t) {
        return stamp(t).slice(0, 8);
    }

    property Timer open: Timer {
        interval: 300
        running: true
        onTriggered: ShellState.calendarOpen = true
    }
    property Timer load: Timer {
        interval: 700
        running: true
        onTriggered: {
            const now = Date.now();
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            const trip = today.getTime() + 3 * 86400000;
            const ics = [
                "BEGIN:VCALENDAR",
                "BEGIN:VEVENT", "UID:call", "SUMMARY:Tasarım incelemesi", "LOCATION:Meet", "DTSTART:" + root.stamp(now + 40 * 60000), "DURATION:PT30M", "END:VEVENT",
                "BEGIN:VEVENT", "UID:standup", "SUMMARY:Standup", "DTSTART:" + root.day(today.getTime() - 20 * 86400000) + "T060000", "DURATION:PT15M", "RRULE:FREQ=DAILY", "END:VEVENT",
                "BEGIN:VEVENT", "UID:trip", "SUMMARY:İzmir", "DTSTART;VALUE=DATE:" + root.day(trip), "DTEND;VALUE=DATE:" + root.day(trip + 2 * 86400000), "END:VEVENT",
                "END:VCALENDAR"
            ].join("\r\n");
            Events.events = EV.parseIcs(ics);
            Events.expand();
        }
    }
    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            if (!Events.next || Events.next.title !== "Tasarım incelemesi")
                console.warn("next event:", JSON.stringify(Events.next));
            const t = new Date();
            const iso = Qt.formatDate(t, "yyyy-MM-dd");
            const names = Events.on(iso).map(e => e.title).join(",");
            if (names.indexOf("Standup") < 0 || names.indexOf("Tasarım incelemesi") < 0)
                console.warn("today:", names);
        }
    }

    function run() {
    }
}
