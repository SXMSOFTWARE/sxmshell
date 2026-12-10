pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.integrations
import qs.themes
import "../core/Tools.js" as T
import "../core/Profile.js" as P

// Screen recording (scripts/record.sh, wf-recorder): a region or the
// focused screen, with what plays when Config.tools.recordAudio is on.
// The bar shows a red dot and the time while it records; stop() finishes
// the file (SIGINT).
Singleton {
    id: root

    readonly property bool recording: proc.running && started
    property bool started: false
    property int seconds: 0
    readonly property string time: T.elapsed(seconds)
    property string file: ""
    property string error: ""
    readonly property string directory: P.expandHome(Config.tools.recordDirectory, Paths.home)

    function start(mode) {
        if (proc.running)
            return;
        ShellState.closeAll();
        ShellState.screenshotOpen = false;
        error = "";
        seconds = 0;
        started = false;
        file = directory + "/" + T.recordFile(new Date());
        const out = Compositor.focusedScreen?.name ?? "";
        const audio = Config.tools.recordAudio && Audio.sink?.name ? Audio.sink.name + ".monitor" : "";
        proc.command = [Paths.script("record.sh"), mode === "screen" ? "screen" : "region", out, audio, file];
        // Popups close before the region is picked.
        settle.restart();
    }
    function stop() {
        if (proc.running)
            proc.signal(2);
    }
    function toggle(mode) {
        if (proc.running)
            stop();
        else
            start(mode);
    }

    Timer {
        id: settle
        interval: Theme.anim.medium + 120
        onTriggered: proc.running = true
    }
    // The region is picked (slurp ended) when the file starts to grow;
    // until then the clock does not run. A second is near enough.
    Timer {
        interval: 1000
        repeat: true
        running: proc.running
        onTriggered: {
            if (!root.started)
                root.started = true;
            else
                root.seconds += 1;
        }
    }

    Process {
        id: proc
        stderr: StdioCollector {
            id: err
        }
        onExited: code => {
            const wasStarted = root.started;
            root.started = false;
            if (code === 2)
                return;
            if (code === 3) {
                root.error = err.text.trim() || I18n.t("wf-recorder is not installed");
                Quickshell.execDetached(["notify-send", "-a", "Recorder", I18n.t("Cannot record"), root.error + " (sudo pacman -S wf-recorder)"]);
                return;
            }
            if (wasStarted || code === 0)
                Quickshell.execDetached(["notify-send", "-a", "Recorder", "-u", "low", I18n.t("Recording saved"), root.file.replace(Paths.home, "~")]);
        }
    }
}
