pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.core
import "../core/Timer.js" as T

// Timer and Pomodoro. One runs at a time; Cat Island shows it, the cat and
// a chime say when it is over. Started from the control center, the
// launcher ("timer 10m") or `qs -c sxmshell ipc call timer start 10`.
Singleton {
    id: root

    // "" (none) | timer | pomodoro
    property string mode: ""
    // timer | work | short | long
    property string phase: ""
    property bool paused: false
    property real endsAt: 0
    property int total: 0
    property int left: 0
    // Work rounds finished in this Pomodoro.
    property int done: 0
    readonly property bool running: mode !== ""
    readonly property string label: T.format(left)
    readonly property real progress: T.progress(left, total)
    // A short "finished" state the island and the cat react to.
    property bool justFinished: false
    property bool _silentBefore: false
    property bool _silenced: false

    signal finished(string phase)

    function start(seconds) {
        const s = Math.max(1, Math.round(seconds));
        stop();
        mode = "timer";
        phase = "timer";
        _run(s);
        if (s % 60 === 0)
            Config.timer.lastMinutes = s / 60;
    }
    function startText(text) {
        const s = T.parse(text);
        if (s > 0)
            start(s);
        return s > 0;
    }
    function pomodoro() {
        stop();
        mode = "pomodoro";
        done = 0;
        _phase("work", Config.timer.work * 60);
    }
    function pause() {
        if (!running || paused)
            return;
        paused = true;
        left = Math.max(0, Math.ceil((endsAt - Date.now()) / 1000));
        tick.stop();
    }
    function resume() {
        if (!running || !paused)
            return;
        paused = false;
        endsAt = Date.now() + left * 1000;
        tick.restart();
    }
    function togglePause() {
        if (paused)
            resume();
        else
            pause();
    }
    // Pomodoro: on to the next round now.
    function skip() {
        if (mode !== "pomodoro")
            return;
        const n = T.next(phase, done, _cfg());
        done = n.done;
        _phase(n.phase, n.seconds);
    }
    function stop() {
        tick.stop();
        _unsilence();
        mode = "";
        phase = "";
        paused = false;
        left = 0;
        total = 0;
    }
    function toggle() {
        if (running)
            stop();
        else
            pomodoro();
    }

    function _cfg() {
        return { work: Config.timer.work, shortBreak: Config.timer.shortBreak, longBreak: Config.timer.longBreak, every: Config.timer.every };
    }
    function _run(seconds) {
        total = seconds;
        left = seconds;
        paused = false;
        endsAt = Date.now() + seconds * 1000;
        tick.restart();
    }
    function _phase(p, seconds) {
        phase = p;
        if (p === "work" && Config.timer.focusDuringWork)
            _silence();
        else
            _unsilence();
        _run(seconds);
    }
    function _silence() {
        if (_silenced)
            return;
        _silentBefore = Config.notifications.dnd;
        _silenced = true;
        Config.notifications.dnd = true;
    }
    function _unsilence() {
        if (!_silenced)
            return;
        _silenced = false;
        Config.notifications.dnd = _silentBefore;
    }
    function _tick() {
        left = Math.max(0, Math.ceil((endsAt - Date.now()) / 1000));
        if (left > 0)
            return;
        const was = phase;
        if (Config.timer.sound)
            Sounds.play("timer.wav");
        justFinished = true;
        finishedHold.restart();
        root.finished(was);
        if (mode === "pomodoro") {
            const n = T.next(phase, done, _cfg());
            done = n.done;
            _notify(was === "work" ? I18n.t("Time for a break") : I18n.t("Back to work"), was === "work" ? I18n.t("%1 minutes", [Math.round(n.seconds / 60)]) : I18n.t("Round %1", [done + 1]));
            if (Config.timer.autoNext) {
                _phase(n.phase, n.seconds);
            } else {
                tick.stop();
                phase = n.phase;
                total = n.seconds;
                left = n.seconds;
                paused = true;
                _unsilence();
            }
        } else {
            _notify(I18n.t("Time is up"), T.format(total));
            stop();
        }
    }
    function _notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Timer", "-i", "timer", "-h", "string:x-canonical-private-synchronous:sxmshell-timer", title, body]);
    }

    Timer {
        id: tick
        interval: 250
        repeat: true
        onTriggered: root._tick()
    }
    Timer {
        id: finishedHold
        interval: 4000
        onTriggered: root.justFinished = false
    }
}
