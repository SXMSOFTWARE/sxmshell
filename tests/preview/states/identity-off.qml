import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// identity "off": no cat moments, no drips, Material icons, static logo.
QtObject {
    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property Timer check: Timer {
        interval: 700
        running: true
        onTriggered: {
            checked = true;
            if (CatMoments.enabled)
                console.warn("cat moments should be off");
            const l = StubDesktop.windowByNamespace("sxmshell-launcher");
            if (l && l.inkReveal)
                console.warn("no ink reveal when identity is off");
        }
    }

    function run() {
        Config.identity.intensity = "off";
        ShellState.toggleControlCenter("main");
    }
}
