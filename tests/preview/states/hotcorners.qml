import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Hot corners: one see-through window per chosen corner; resting the
// pointer there runs its action. "Nothing" corners get no window.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1300

    function run() {
        Config.hotCorners.topLeft = "overview";
        Config.hotCorners.bottomRight = "launcher";
        Config.hotCorners.topRight = "none";
        Config.hotCorners.enabled = true;
    }

    property Timer check: Timer {
        interval: 700
        running: true
        onTriggered: {
            root.checked = true;
            const corners = [];
            for (let i = 0; i < StubDesktop.windows.length; i++)
                if (StubDesktop.windows[i].namespace === "sxmshell-hotcorner")
                    corners.push(StubDesktop.windows[i]);
            if (corners.length !== 2)
                return console.warn("corner windows:", corners.length);
            const tl = corners.find(c => c.objectName === "hotCorner-topLeft");
            if (!tl || tl.implicitWidth > 4)
                return console.warn("top-left corner:", tl?.implicitWidth);
            tl.fire();
            if (!ShellState.overviewOpen)
                console.warn("overview not opened by the corner");
            ShellState.overviewOpen = false;
        }
    }
}
