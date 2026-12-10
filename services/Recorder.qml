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
import "../core/UserDirs.js" as UD

// Screen recording (scripts/record.sh, wf-recorder): a region or a screen,
// with what plays when Config.tools.recordAudio is on.
//   picking    the region or screen is being chosen (slurp)
//   recording  wf-recorder runs: the bar shows a red dot and the time
// stop() sends SIGINT to wf-recorder, which finishes the file; while
// picking it cancels the pick.
Singleton {
    id: root

    // record.sh said "#recording".
    property bool started: false
    readonly property bool busy: proc.running
    readonly property bool picking: proc.running && !started
    readonly property bool recording: proc.running && started
    property int seconds: 0
    readonly property string time: T.elapsed(seconds)
    property string file: ""
    property string error: ""
    property bool noAudio: false
    // The default folder goes in the user's own (Videolar, Resimler…).
    readonly property string directory: UD.localize(Config.tools.recordDirectory, "~/Videos", Paths.videos, Paths.home)

    function start(mode) {
        if (proc.running || settle.running)
            return;
        ShellState.closeAll();
        ShellState.screenshotOpen = false;
        error = "";
        noAudio = false;
        seconds = 0;
        started = false;
        file = directory + "/" + T.recordFile(new Date());
        const out = mode === "screen" ? (Compositor.focusedScreen?.name ?? "") : "";
        const audio = Config.tools.recordAudio && Audio.sink?.name ? Audio.sink.name + ".monitor" : "";
        proc.command = ["sh", Paths.script("record.sh"), mode === "screen" ? "screen" : "region", out, audio, file];
        // Says at once that the key arrived, and what to do next.
        root.notice(mode === "screen" && out === "" ? I18n.t("Click the screen to record") : mode === "screen" ? I18n.t("Recording %1", [out]) : I18n.t("Pick the area to record"), I18n.t("Esc cancels; the same key or the red dot in the bar stops it."));
        // Popups close before the region is picked.
        settle.restart();
    }
    function stop() {
        if (settle.running) {
            settle.stop();
            return;
        }
        if (!proc.running)
            return;
        const pid = proc.processId;
        if (pid > 0)
            Quickshell.execDetached(["pkill", "-INT", "-P", String(pid), started ? "wf-recorder" : "slurp"]);
        else if (typeof proc.signal === "function")
            proc.signal(2);
        // Still going after that: any wf-recorder, then the script itself.
        force.restart();
    }
    // One notification that the next one replaces.
    function notice(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Recorder", "-u", "low", "-t", "4000", "-h", "string:x-canonical-private-synchronous:sxmshell-record", title, body]);
    }
    function toggle(mode) {
        if (proc.running || settle.running)
            stop();
        else
            start(mode);
    }

    Timer {
        id: settle
        interval: Theme.anim.medium + 120
        onTriggered: proc.running = true
    }
    Timer {
        id: force
        interval: 4000
        onTriggered: {
            if (!proc.running)
                return;
            if (root.started) {
                Quickshell.execDetached(["pkill", "-INT", "-x", "wf-recorder"]);
                kill.restart();
            } else {
                proc.running = false;
            }
        }
    }
    Timer {
        id: kill
        interval: 6000
        onTriggered: proc.running = false
    }
    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.seconds += 1
    }

    Process {
        id: proc
        stdout: SplitParser {
            onRead: line => {
                if (line === "#recording") {
                    root.started = true;
                    root.seconds = 0;
                } else if (line === "#noaudio") {
                    root.noAudio = true;
                }
            }
        }
        stderr: StdioCollector {
            id: err
        }
        onRunningChanged: if (!running) {
            force.stop();
            kill.stop();
        }
        onExited: code => {
            const wasStarted = root.started;
            root.started = false;
            if (code === 2) {
                root.notice(I18n.t("Recording cancelled"), I18n.t("No area was picked."));
                return;
            }
            if (!wasStarted && code !== 3 && code !== 0) {
                root.error = err.text.trim().split("\n").pop() || I18n.t("wf-recorder stopped (exit %1)", [code]);
                Quickshell.execDetached(["notify-send", "-a", "Recorder", I18n.t("Recording failed"), root.error]);
                return;
            }
            if (code === 3) {
                root.error = err.text.trim() || I18n.t("wf-recorder is not installed");
                Quickshell.execDetached(["notify-send", "-a", "Recorder", I18n.t("Cannot record"), root.error + " (sudo pacman -S wf-recorder slurp)"]);
                return;
            }
            if (code !== 0) {
                root.error = err.text.trim().split("\n").pop() || I18n.t("wf-recorder stopped (exit %1)", [code]);
                Quickshell.execDetached(["notify-send", "-a", "Recorder", I18n.t("Recording failed"), root.error + "\n" + I18n.t("Details: %1", ["~/.cache/sxmshell/record.log"])]);
                return;
            }
            Quickshell.execDetached(["notify-send", "-a", "Recorder", "-u", "low", I18n.t("Recording saved") + (root.noAudio ? " " + I18n.t("(without sound)") : ""), root.file.replace(Paths.home, "~")]);
        }
    }
}
