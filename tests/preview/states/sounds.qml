import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Shell sounds: the welcome bell once per login (a marker in the runtime
// folder keeps a shell restart quiet), a soft tick when the volume
// changes (not for every step of a fast run of changes, not while muted),
// and both can be turned off.
QtObject {
    id: root

    property bool checked: false

    function run() {
    }
    property int grabAt: 3600
    property int finishAt: 4300

    function plays(name) {
        return StubDesktop.detached.filter(c => c.indexOf("assets/sounds/" + name) >= 0);
    }

    property Timer welcome: Timer {
        interval: 2600
        running: true
        onTriggered: {
            const w = root.plays("welcome.wav");
            if (w.length !== 1)
                return console.warn("welcome plays:", w.length);
            if (w[0].indexOf("sxmshell-welcomed") < 0)
                console.warn("welcome not once per login:", w[0]);
            if (root.plays("volume.wav").length)
                console.warn("start-up volume reading played a tick");
            // A run of quick changes: one tick at the start, then quiet.
            Audio.setVolume(0.5);
            Audio.setVolume(0.55);
            Audio.setVolume(0.6);
        }
    }
    property Timer ticks: Timer {
        interval: 2900
        running: true
        onTriggered: {
            const n = root.plays("volume.wav").length;
            if (n < 1 || n > 2)
                console.warn("ticks for three quick changes:", n);
            root.beforeMute = n;
            // Muting is silent (setting a volume unmutes, so not that).
            Audio.toggleMute();
        }
    }
    property Timer muted: Timer {
        interval: 3200
        running: true
        onTriggered: {
            const before = root.plays("volume.wav").length;
            if (before !== root.beforeMute)
                console.warn("ticked while muted:", before, root.beforeMute);
            root.mutedCount = before;
            Audio.toggleMute();
            Config.sound.feedback = false;
            Audio.setVolume(0.7);
        }
    }
    property int mutedCount: 0
    property int beforeMute: 0
    property Timer off: Timer {
        interval: 3500
        running: true
        onTriggered: {
            root.checked = true;
            const n = root.plays("volume.wav").length;
            // Unmuting is a change you hear: one tick for it is fine, none
            // for the change with ticks off.
            if (n > root.mutedCount + 1)
                console.warn("ticked with sounds off:", n, root.mutedCount);
            Config.sound.feedback = true;
            Sounds.checkSpeakers();
            const c = StubDesktop.detached.filter(x => x.indexOf("scripts/sxm-sound-check.py") >= 0);
            if (c.length !== 1)
                console.warn("sound check not opened in a terminal:", c.length);
            ShellState.openSettings("system");
        }
    }
}
