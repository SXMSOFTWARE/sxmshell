pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core

// Shell sounds (assets/sounds, made by make.py): a soft tick when the
// volume changes and a bell once per login. Played with pw-play (PipeWire),
// paplay when that is missing.
Singleton {
    id: root

    readonly property string dir: Paths.shellDir + "/assets/sounds"
    // Readings while the shell starts are not changes.
    property bool armed: false
    property real lastTick: 0

    function play(file) {
        const f = dir + "/" + file;
        Quickshell.execDetached(["sh", "-c", "command -v pw-play >/dev/null && exec pw-play \"$1\" || exec paplay \"$1\"", "sh", f]);
    }

    // The volume changed: one tick at the start of a run of changes (a held
    // key or a scroll), so it never rattles. Nothing while muted.
    function volumeChanged() {
        if (!armed || !Config.sound.feedback || Audio.muted)
            return;
        const now = Date.now();
        if (now - lastTick < 140) {
            lastTick = now;
            return;
        }
        lastTick = now;
        play("volume.wav");
    }

    function test() {
        play("welcome.wav");
    }

    // A silent speaker: the step-by-step check (scripts/sxm-sound-check.py)
    // in a terminal, where it can ask which output was heard.
    function checkSpeakers() {
        Quickshell.execDetached([Config.launcher.terminal, "-e", "bash", "-c", "python3 \"$1\"; echo; read -n1 -p 'Press a key to close'", "bash", Paths.shellDir + "/scripts/sxm-sound-check.py"]);
    }

    function start() {
        arm.start();
        if (Config.sound.welcome)
            welcome.start();
    }

    Timer {
        id: arm
        interval: 1500
        onTriggered: root.armed = true
    }
    // Once per login: a marker in the runtime folder keeps shell restarts
    // quiet. Waits a moment for PipeWire.
    Timer {
        id: welcome
        interval: 1800
        onTriggered: Quickshell.execDetached(["sh", "-c", "m=\"${XDG_RUNTIME_DIR:-/tmp}/sxmshell-welcomed\"; [ -e \"$m\" ] && exit 0; : >\"$m\"; command -v pw-play >/dev/null && exec pw-play \"$1\" || exec paplay \"$1\"", "sh", root.dir + "/welcome.wav"])
    }

    Connections {
        target: Audio
        function onVolumeChanged() {
            root.volumeChanged();
        }
        function onMutedChanged() {
            root.volumeChanged();
        }
    }
}
