import QtQuick
import qs.config
import qs.services

// The cat in every placement reacts to blink / twitch without errors.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1400
    property int finishAt: 1500
    property int step: 0

    property Timer t: Timer {
        interval: 300
        repeat: true
        running: true
        onTriggered: {
            root.step++;
            CatMoments.blinkNow();
            CatMoments.twitch();
            if (root.step === 1) {
                Config.layout.id = "islands";
                Config.mascot.placement = "bar";
            } else if (root.step === 2) {
                Config.mascot.placement = "dock";
            } else if (root.step === 3) {
                root.checked = true;
                running = false;
            }
        }
    }

    function run() {
        Config.mascot.placement = "island";
    }
}
