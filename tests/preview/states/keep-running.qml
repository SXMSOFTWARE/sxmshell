import QtQuick
import Quickshell
import qs.services

// A long-running helper that stops on its own (here nvidia-smi, which
// the stub ends at once, as after a driver reload) is started again after
// 1 s, then 2 s, and not at all once nothing shows the GPU.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 500
    property int finishAt: 7500

    function runs() {
        return StubDesktop.started.filter(c => c.indexOf("nvidia-smi --query-gpu") >= 0).length;
    }

    // Touch Gpu now, so its detection is over before the test sets the vendor.
    function run() {
        Gpu.release();
    }

    property Timer begin: Timer {
        interval: 600
        running: true
        onTriggered: {
            Gpu.vendor = "nvidia";
            Gpu.acquire();
        }
    }
    property Timer first: Timer {
        interval: 1200
        running: true
        onTriggered: {
            if (root.runs() !== 1)
                console.warn("runs at 1.2 s:", root.runs());
            if (Math.abs(Gpu.usage - 0.37) > 0.001 || Gpu.temp !== 61)
                console.warn("sample:", Gpu.usage, Gpu.temp);
        }
    }
    property Timer second: Timer {
        interval: 2300
        running: true
        onTriggered: if (root.runs() !== 2)
            console.warn("runs at 2.3 s (one restart after 1 s):", root.runs())
    }
    property Timer third: Timer {
        interval: 3300
        running: true
        onTriggered: if (root.runs() !== 2)
            console.warn("runs at 3.3 s (next wait is 2 s):", root.runs())
    }
    property Timer fourth: Timer {
        interval: 4300
        running: true
        onTriggered: {
            if (root.runs() !== 3)
                console.warn("runs at 4.3 s:", root.runs());
            Gpu.release();
        }
    }
    property Timer done: Timer {
        interval: 7200
        running: true
        onTriggered: {
            if (root.runs() !== 3)
                console.warn("restarted after release:", root.runs());
            root.checked = true;
        }
    }
}
