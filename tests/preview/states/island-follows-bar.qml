import QtQuick
import Quickshell
import qs.config

// Cat Island lives in the top bar: it goes away when the bar is turned off
// or moved to the bottom, and comes back with it.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 1600
    property int step: 0

    function expect(present, why) {
        const w = StubDesktop.windowByNamespace("sxmshell-island");
        const shown = !!w && w.visible;
        if (shown !== present)
            console.warn("island " + (shown ? "shown" : "missing") + " " + why);
    }

    property Timer t: Timer {
        interval: 300
        repeat: true
        running: true
        onTriggered: {
            root.step++;
            if (root.step === 1) {
                root.expect(true, "with the default top bar");
                Config.bar.position = "bottom";
            } else if (root.step === 2) {
                root.expect(false, "with the bar at the bottom");
                Config.bar.position = "top";
                Config.bar.enabled = false;
            } else if (root.step === 3) {
                root.expect(false, "with the bar turned off");
                Config.bar.enabled = true;
            } else if (root.step === 4) {
                root.expect(true, "after turning the bar back on");
                root.checked = true;
                running = false;
            }
        }
    }

    function run() {}
}
