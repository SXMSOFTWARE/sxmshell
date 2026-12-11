pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/Perf.js" as Perf

// Settings -> System -> Performance and memory.
//
//   profile     fast | balanced | low (Config.performance.memory)
//   keepMs      how long a closed window stays built (SafeModule.keepMs)
//   preload     launcher and control center are built at start
//   sleeping    the screen is locked or off: sampling, the visualizer,
//               the cat's blinks and the live wallpaper stop
//   saving      on battery with the battery saver on
//   pollScale   periodic sampling runs this many times slower
//
// The shell's own memory (`rssKib`, `pssKib`) is read from /proc/self only
// while something shows it (acquire/release).
Singleton {
    id: root

    readonly property string profile: Perf.profile(Config.performance.memory)
    readonly property int keepMs: Perf.keepMs(profile, Config.performance.keepSeconds)
    readonly property bool preload: Perf.preload(profile)
    readonly property bool preloadRare: Perf.preloadRare(profile)
    readonly property bool sleeping: Config.performance.pauseWhenAway && (ShellState.locked || ShellState.screensOff)
    readonly property bool screensDark: Config.performance.pauseWhenAway && ShellState.screensOff
    readonly property bool saving: Config.performance.batterySaver && Power.hasBattery && Power.usingBattery
    readonly property real pollScale: Perf.pollScale(saving)

    property real rssKib: -1
    property real pssKib: -1
    readonly property string memoryText: Perf.mb(pssKib >= 0 ? pssKib : rssKib)
    property int users: 0
    property real freedAt: 0

    function acquire() {
        users += 1;
    }
    function release() {
        users = Math.max(0, users - 1);
    }

    // Lets the JavaScript engine collect what closed windows left behind
    // and lets go of every closed lazy window now.
    signal freeRequested
    function freeMemory() {
        freeRequested();
        Qt.callLater(() => {
            gc();
            root.freedAt = Date.now();
            sample.restart();
        });
    }

    Timer {
        id: sample
        running: root.users > 0
        interval: 3000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            status.reload();
            rollup.reload();
        }
    }

    FileView {
        id: status
        path: "/proc/self/status"
        onLoaded: root.rssKib = Perf.field(text(), "VmRSS")
    }
    // Proportional share: shared libraries split between processes. Closer
    // to what the shell really costs than RSS. Missing on some kernels.
    FileView {
        id: rollup
        path: "/proc/self/smaps_rollup"
        onLoaded: root.pssKib = Perf.field(text(), "Pss")
    }
}
