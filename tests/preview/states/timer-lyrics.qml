import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services
import "../../../core/LauncherModes.js" as LM

// Timer and lyrics: a timer runs in the island next to the clock; the
// line being sung replaces the title in the island; a finished timer
// chimes and says so; Pomodoro moves from work to a break.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2000
    property int finishAt: 4500

    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = root.find(c, name);
            if (f)
                return f;
        }
        return null;
    }

    function run() {
        Config.layout.id = "catisland";
        Notifications.clearAll();
        Countdown.start(600);
    }

    // Without the icon font the bar's right group here runs past the
    // middle of the screen and the island would make room for it; give the
    // island the room a real bar leaves.
    property Timer room: Timer {
        interval: 1500
        running: true
        onTriggered: {
            const island = StubDesktop.windowByNamespace("sxmshell-island");
            if (island)
                ShellState.setBarReach(island.modelData.name, 405, 1400);
        }
    }
    property Timer lyric: Timer {
        interval: 1700
        running: true
        onTriggered: {
            if (Lyrics.status !== "found" || Lyrics.lines.length !== 5)
                console.warn("lyrics:", Lyrics.status, Lyrics.lines.length);
            if (Lyrics.line !== "Look and see her eyes, they glow")
                console.warn("line at 1:37:", Lyrics.line);
            const fetch = StubDesktop.started.find(c => c.indexOf("lrclib.net/api/get?") >= 0) || "";
            if (fetch.indexOf("track_name=Midnight%20City") < 0 || fetch.indexOf("artist_name=M83") < 0)
                console.warn("lrclib request:", fetch);
            const island = StubDesktop.windowByNamespace("sxmshell-island");
            if (island)
                island.recent = null;
            const l = island ? root.find(island.contentItem, "islandLyric") : null;
            if (!l || !l.visible || l.text !== Lyrics.line)
                console.warn("no lyric in the island:", island?.islandState, l?.text);
            if (Countdown.label !== "9:59" && Countdown.label !== "9:58")
                console.warn("timer label:", Countdown.label);
        }
    }
    property Timer quick: Timer {
        interval: 2100
        running: true
        onTriggered: {
            if (LM.mode("timer 1s").kind !== "timer")
                console.warn("launcher timer mode");
            Countdown.start(1);
        }
    }
    property Timer over: Timer {
        interval: 4300
        running: true
        onTriggered: {
            root.checked = true;
            if (Countdown.running)
                console.warn("timer still running:", Countdown.left);
            if (!StubDesktop.detached.some(c => c.indexOf("Timer") >= 0 && c.indexOf("notify-send") >= 0))
                console.warn("no 'time is up' notification:", JSON.stringify(StubDesktop.detached.slice(-3)));
            if (!StubDesktop.detached.some(c => c.indexOf("timer.wav") >= 0))
                console.warn("no chime");
            Countdown.pomodoro();
            if (Countdown.phase !== "work" || Countdown.total !== Config.timer.work * 60)
                console.warn("pomodoro:", Countdown.phase, Countdown.total);
            Countdown.skip();
            if (Countdown.phase !== "short" || Countdown.done !== 1)
                console.warn("skip:", Countdown.phase, Countdown.done);
            Countdown.stop();
        }
    }
}
