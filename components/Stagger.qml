import QtQuick
import qs.themes

// List rows appearing one after another when the list comes into view.
// In a delegate:
//     Stagger { id: stagger; index: entry.index; play: root.open }
//     opacity: stagger.opacity
//     transform: Translate { y: stagger.y }
// Only the first rows wait (at most `maxDelay`); rows made later, e.g. by
// scrolling, just show.
QtObject {
    id: root

    property int index: 0
    property bool play: false
    property int step: 18
    property int maxDelay: 160
    property real travel: Math.max(0, Theme.anim.travel * 0.5)

    property real t: 1
    readonly property real opacity: t
    readonly property real y: (1 - t) * travel

    property SequentialAnimation anim: SequentialAnimation {
        PauseAnimation {
            duration: Math.min(root.maxDelay, root.index * root.step)
        }
        NumberAnimation {
            target: root
            property: "t"
            to: 1
            duration: Theme.anim.medium
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.anim.emphasizedDecel
        }
    }

    onPlayChanged: {
        anim.stop();
        if (!play || !Theme.anim.enabled || index * step > maxDelay * 2) {
            t = 1;
            return;
        }
        t = 0;
        anim.start();
    }
}
