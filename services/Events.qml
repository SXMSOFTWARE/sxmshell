pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/Events.js" as EV

// Calendar events read from .ics files (core/Events.js). Read at start, every
// 15 minutes and when the calendar opens; nothing runs when events are off.
// Only the weeks around today are expanded, so a long history costs little.
Singleton {
    id: root

    readonly property bool enabled: Config.calendar.events
    readonly property var folders: [Paths.dataHome + "/sxmshell/calendars", Paths.home + "/.calendars", Paths.dataHome + "/khal", Paths.dataHome + "/vdirsyncer", Paths.dataHome + "/evolution/calendar"].concat((Config.calendar.eventFolders || []).map(f => f.replace(/^~(?=\/|$)/, Paths.home)))

    property var events: []
    // Repeats from 45 days back to 75 days ahead, soonest first.
    property var list: []
    // "YYYY-MM-DD" -> [occurrence]
    property var days: ({})
    // Running now or starting within the hour (the island shows it).
    readonly property var next: {
        const now = Time.now.getTime(); // re-read every minute
        return EV.upcoming(list, now, 3600000);
    }
    property bool loaded: false

    function refresh() {
        if (!enabled) {
            clear();
            return;
        }
        read.running = false;
        // Every .ics under the folders (up to 3000 files, 1 MiB each, 8 MB in all).
        read.command = ["sh", "-c", "for d; do [ -d \"$d\" ] && find -L \"$d\" -maxdepth 6 -type f -name '*.ics' -size -1024k 2>/dev/null; done | head -n 3000 | while IFS= read -r f; do cat -- \"$f\"; printf '\\n'; done | head -c 8000000", "sh"].concat(folders);
        read.running = true;
    }

    function clear() {
        events = [];
        list = [];
        days = {};
    }

    function expand() {
        const d = new Date();
        const from = new Date(d.getFullYear(), d.getMonth(), d.getDate() - 45).getTime();
        const to = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 75).getTime();
        list = EV.occurrences(events, from, to);
        days = EV.byDay(list);
    }

    function on(iso) {
        return days[iso] || [];
    }

    onEnabledChanged: refresh()
    onFoldersChanged: refresh()
    Component.onCompleted: refresh()

    Connections {
        target: ShellState
        function onCalendarOpenChanged() {
            if (ShellState.calendarOpen)
                root.refresh();
        }
    }

    Timer {
        running: root.enabled
        repeat: true
        interval: 15 * 60 * 1000
        onTriggered: root.refresh()
    }

    Process {
        id: read
        stdout: StdioCollector {
            onStreamFinished: {
                root.events = EV.parseIcs(text);
                root.expand();
                root.loaded = true;
            }
        }
    }
}
