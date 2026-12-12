pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.themes
import "../../core/Drip.js" as Drip

// A few paint drips hanging from the top edge of a card, the SxM graffiti
// signature. Shown from identity "subtle" up. `minIntensity: "full"` marks
// the bold drips of the full identity: with "subtle" they shrink to a thin,
// faint silhouette along the edge, as the identity spec asks.
//   Card { DripEdge { seed: 3 } ... }
// Each drip pools along the edge, narrows and ends in a teardrop (Drip.js).
// When the card appears they run down from the edge, one after another, and
// a drop now and then swells a little; both follow the motion settings.
// They stay short so they hang in the card's top padding instead of over
// the text under it.
Item {
    id: root

    property int seed: 1
    property string minIntensity: "subtle"
    // Smaller drips for small cards (a notification), so they stay out of
    // the title.
    property bool small: false
    property color color: Theme.alpha(Theme.colors.accent, 0.9)
    readonly property bool active: Config.identity.intensity === "full" || Config.identity.intensity === "subtle"
    readonly property bool thin: Config.identity.intensity === "subtle" && minIntensity === "full"
    readonly property real k: (thin ? 0.55 : 1) * (small ? 0.62 : 1)
    readonly property int count: width < 260 ? 2 : 3

    // Deterministic pseudo-random in [0, 1) per (seed, k).
    function rnd(k) {
        const x = Math.sin(seed * 12.9898 + k * 78.233) * 43758.5453;
        return x - Math.floor(x);
    }

    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 26 * k
    visible: active
    opacity: thin ? 0.6 : 1
    z: 10

    // 0 -> 1 while the drips run down; started again whenever they show.
    property real run: 1
    onVisibleChanged: if (visible)
        restart()
    Component.onCompleted: restart()
    function restart() {
        runAnim.stop();
        if (!Theme.anim.enabled) {
            run = 1;
            return;
        }
        run = 0;
        runAnim.start();
    }
    NumberAnimation {
        id: runAnim
        target: root
        property: "run"
        from: 0
        to: 1
        duration: Theme.anim.slow * 2.4
        easing.type: Easing.OutCubic
    }

    Repeater {
        // Two drips on narrow cards (notifications), three on panels.
        model: root.count

        Shape {
            id: drip

            required property int index
            // The third drip is a short one: real paint never runs evenly.
            readonly property real stem: (3.2 + root.rnd(index + 10) * 2.4) * root.k
            readonly property real fullLen: (index === 2 ? 4.5 + root.rnd(index + 20) * 3 : 6 + root.rnd(index + 20) * 8) * root.k
            readonly property real drop: stem * (0.95 + root.rnd(index + 30) * 0.35)
            // Each drip starts a little after the one before.
            readonly property real t: Math.max(0, Math.min(1, root.run * 1.5 - index * 0.25))
            readonly property real r: drop * Math.max(0.35, t) * (1 + 0.12 * pulse.v)
            readonly property real len: fullLen * t
            readonly property real cx: width / 2

            x: root.width * ((index + 0.5) / root.count + (root.rnd(index) - 0.5) * 0.18) - width / 2
            width: Drip.width(stem, drop * 1.12)
            height: Drip.height(stem, fullLen, drop * 1.12)
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: root.color
                strokeWidth: -1
                strokeColor: "transparent"
                PathSvg {
                    path: Drip.path(drip.cx, drip.stem, drip.len, drip.r)
                }
            }

            // Wet shine on the drop.
            Rectangle {
                width: drip.r * 0.7
                height: drip.r * 0.5
                radius: height / 2
                x: drip.cx - drip.r * 0.55
                y: drip.len + drip.r * 0.45
                rotation: -30
                color: Qt.rgba(1, 1, 1, 0.28)
                visible: !root.thin && drip.t > 0.6
            }

            // Now and then a drop gathers a little more paint and lets it go.
            QtObject {
                id: pulse
                property real v: 0
            }
            SequentialAnimation {
                running: Theme.anim.running && root.visible && !root.thin && drip.index !== 2 && root.run >= 1
                loops: Animation.Infinite
                PauseAnimation {
                    duration: 4200 + root.rnd(drip.index + 40) * 5000
                }
                NumberAnimation {
                    target: pulse
                    property: "v"
                    to: 1
                    duration: 1100
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    target: pulse
                    property: "v"
                    to: 0
                    duration: 380
                    easing.type: Easing.OutBack
                }
            }
        }
    }
}
