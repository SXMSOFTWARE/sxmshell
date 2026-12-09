import QtQuick
import qs.config
import qs.core
import qs.services

// Switch layouts at runtime with the control center open and notification
// history present: no QML errors, nothing lost.
QtObject {
    id: root

    property bool checked: false
    property int finishAt: 1500
    property int grabAt: 1500
    property int historyBefore: -1
    property int step: 0

    property Timer t: Timer {
        interval: 300
        repeat: true
        running: true
        onTriggered: {
            root.step++;
            if (root.step === 1) {
                root.historyBefore = Notifications.history.length;
                Config.layout.id = "islands";
            } else if (root.step === 2) {
                if (LayoutManager.id !== "islands")
                    console.warn("layout did not switch to islands:", LayoutManager.id);
                if (LayoutManager.sections("center").indexOf("clock") < 0)
                    console.warn("islands layout lost its clock");
                Config.layout.id = "catisland";
            } else if (root.step === 3) {
                if (LayoutManager.id !== "catisland")
                    console.warn("layout did not switch back:", LayoutManager.id);
                if (Notifications.history.length !== root.historyBefore)
                    console.warn("history changed", root.historyBefore, "->", Notifications.history.length);
                if (!ShellState.controlCenterOpen)
                    console.warn("control center closed by layout switch");
                root.checked = true;
                running = false;
            }
        }
    }

    function run() {
        ShellState.toggleControlCenter("main");
    }
}
