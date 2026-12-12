import QtQuick
import qs.themes
import "../core/Motion.js" as Motion

// The one way popups and panels come and go. Put it inside the panel and
// bind the panel to it:
//
//     PopupMotion { id: motion; shown: root.open; from: "top" }
//     opacity: motion.opacity
//     scale: motion.scale
//     transform: Translate { x: motion.x; y: motion.y }
//
// Arriving decelerates (springs a little with the lively profile);
// leaving is quicker and accelerates away. A change midway turns round
// from where it is.
QtObject {
    id: root

    property bool shown: false
    // Where it comes from: top, bottom, left, right or center (no slide).
    property string from: "center"
    property real travel: Theme.anim.travel
    // Scale when closed.
    property real closedScale: 0.95

    // 0 closed, 1 open (can pass 1 briefly with the spring).
    property real progress: 0
    readonly property bool moving: anim.running

    // Settings -> Appearance -> Popup style changes how far and how small.
    readonly property var shape: Motion.popupShape(Theme.anim.popupStyle, travel, closedScale)
    readonly property real opacity: Motion.opacityAt(progress)
    readonly property real scale: Motion.scaleAt(progress, shape.scale)
    readonly property real x: Motion.offsetAt(progress, from, shape.travel).x
    readonly property real y: Motion.offsetAt(progress, from, shape.travel).y

    property NumberAnimation anim: NumberAnimation {
        target: root
        property: "progress"
        easing.type: Easing.BezierSpline
    }

    onShownChanged: {
        anim.stop();
        const ms = shown ? Theme.anim.enter : Theme.anim.exit;
        if (ms <= 0) {
            progress = shown ? 1 : 0;
            return;
        }
        anim.duration = ms;
        anim.easing.bezierCurve = shown ? Theme.anim.enterCurve : Theme.anim.exitCurve;
        anim.from = progress;
        anim.to = shown ? 1 : 0;
        anim.start();
    }
    // Opened already when built (a lazily built window).
    Component.onCompleted: progress = shown ? 1 : 0
}
