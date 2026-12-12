import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.services

// The visualizer's cava listens to the default output's monitor through
// pulse, starts again on the new device when the output changes, and moves
// to PipeWire's own capture when the pulse input dies at once.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 4200
    property int finishAt: 4600

    function cavaRuns() {
        return StubDesktop.started.filter(c => c.indexOf("exec cava -p") >= 0);
    }
    function last() {
        const r = cavaRuns();
        return r.length ? r[r.length - 1] : "";
    }

    function run() {
        Cava.acquire();
    }

    property Timer first: Timer {
        interval: 600
        running: true
        onTriggered: {
            if (root.last().indexOf("method = pulse\nsource = alsa_output.pci.monitor") < 0)
                console.warn("not listening to the speakers' monitor:", JSON.stringify(root.last()));
            Pipewire.preferredDefaultAudioSink = Pipewire.headset;
        }
    }
    property Timer moved: Timer {
        interval: 1400
        running: true
        onTriggered: {
            if (root.last().indexOf("source = bluez_output.monitor") < 0)
                console.warn("did not follow the new output:", JSON.stringify(root.last()));
            // The pulse input dies straight away from now on.
            StubProcesses.outputs = [{ match: "method = pulse", code: 1, out: "" }].concat(StubProcesses.outputs);
            Cava.restart();
        }
    }
    property Timer fellBack: Timer {
        interval: 4000
        running: true
        onTriggered: {
            root.checked = true;
            if (Cava.method !== "pipewire")
                console.warn("still on", Cava.method, "after the pulse input died");
            if (root.last().indexOf("method = pipewire") < 0)
                console.warn("not restarted on pipewire:", JSON.stringify(root.last()));
            if (Cava.silent)
                console.warn("no levels after the fall back");
            Cava.release();
        }
    }
}
