pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.components.mascot
import qs.integrations
import qs.services
import qs.themes

// The cat peeking out of a screen corner when a notification arrives, with
// the unread count in its eye. CatMoments decides when (bursts only bump
// the badge); this window only slides in and out. Clicking the cat opens
// the control center.
WlrLayershell {
    id: root

    readonly property string pos: Config.notifications.position
    readonly property bool leftSide: pos.endsWith("left")
    readonly property bool atBottom: pos.startsWith("bottom")
    readonly property string badge: cat.badge
    // Stays in while a panel covers its corner.
    readonly property bool covered: ShellState.controlCenterOpen || ShellState.settingsOpen || ShellState.launcherOpen
    // 0 hidden .. 1 fully out
    property real progress: CatMoments.peeking && !covered ? 1 : 0

    Behavior on progress {
        NumberAnimation {
            duration: Theme.duration(CatMoments.peeking ? 520 : 360)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: CatMoments.peeking ? Theme.anim.curve : Theme.anim.emphasizedAccel
        }
    }

    screen: Compositor.focusedScreen
    namespace: "sxmshell-mascot-peek"
    layer: WlrLayer.Overlay
    exclusiveZone: 0
    color: "transparent"
    visible: progress > 0.001
    implicitWidth: 150
    implicitHeight: 150

    anchors {
        top: !root.atBottom
        bottom: root.atBottom
        left: root.leftSide
        right: !root.leftSide
    }

    margins {
        top: Config.bar.position === "top" ? Config.bar.height + Theme.spacing.lg : Theme.spacing.lg
        bottom: Theme.spacing.xl * 3
    }

    mask: Region {
        item: cat
    }

    Connections {
        target: CatMoments
        function onPeek(count) {
            cat.peekCount(count);
        }
    }

    Mascot {
        id: cat

        size: 120
        mood: "curious"
        count: CatMoments.unread
        lookAt: Qt.point(root.leftSide ? 1 : -1, 0.2)
        animated: Theme.anim.enabled
        // Slides in from the side edge; about a quarter stays hidden behind it.
        x: root.leftSide ? -width * (1 - 0.72 * root.progress) : root.width - width * 0.72 * root.progress
        y: (root.height - height) / 2
        rotation: (root.leftSide ? 24 : -24) * root.progress
        transformOrigin: root.leftSide ? Item.Left : Item.Right

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                CatMoments.peeking = false;
                ShellState.toggleControlCenter("main");
            }
        }
    }
}
