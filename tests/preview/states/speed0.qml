import QtQuick
import Quickshell
import qs.config
import qs.services

// theme.animationSpeed 0: nothing animates, no cat peeks or gets stuck,
// the island still switches state at once.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 3600

    property Timer early: Timer {
        interval: 700
        running: true
        onTriggered: {
            const island = StubDesktop.windowByNamespace("sxmshell-island");
            if (!island)
                return console.warn("no island window");
            if (island.islandState !== "notification")
                console.warn("island should show the notification, got", island.islandState);
            if (island.islandWidth !== island.targetWidth)
                console.warn("island should jump to its size without animation", island.islandWidth, island.targetWidth);
            const peek = StubDesktop.windowByNamespace("sxmshell-mascot-peek");
            if (peek && peek.visible)
                console.warn("no peek when animations are off");
        }
    }

    property Timer later: Timer {
        interval: 3300
        running: true
        onTriggered: {
            root.checked = true;
            const peek = StubDesktop.windowByNamespace("sxmshell-mascot-peek");
            if (peek && peek.visible)
                console.warn("peek visible after the hold");
            if (CatMoments.peeking)
                console.warn("CatMoments still peeking");
        }
    }

    function run() {
        Config.theme.animationSpeed = 0;
        Notifications.clearAll();
        CatMoments.peeking = false;
        StubDesktop.notify({ appName: "Discord", appIcon: "discord", summary: "Ece", body: "Akşam oyun?" });
    }
}
