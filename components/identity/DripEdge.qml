pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.themes

// A few paint drips hanging from the top edge of a card, the SxM graffiti
// signature. Shown from identity "subtle" up; `minIntensity: "full"` keeps
// it to the full identity.
//   Card { DripEdge { seed: 3 } ... }
Item {
    id: root

    property int seed: 1
    property string minIntensity: "subtle"
    property color color: Theme.alpha(Theme.colors.accent, 0.85)
    readonly property bool active: {
        const i = Config.identity.intensity;
        return i === "full" || (i === "subtle" && minIntensity === "subtle");
    }

    // Deterministic pseudo-random in [0, 1) per (seed, k).
    function rnd(k) {
        const x = Math.sin(seed * 12.9898 + k * 78.233) * 43758.5453;
        return x - Math.floor(x);
    }

    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 34
    visible: active
    z: 10

    Repeater {
        model: 3

        Shape {
            id: drip

            required property int index
            readonly property real w: 4.5 + root.rnd(index + 10) * 3
            readonly property real len: 6 + root.rnd(index + 20) * 14
            readonly property real r: w * 0.95

            x: root.width * (0.14 + 0.3 * index + root.rnd(index) * 0.16)
            width: r * 2 + 2
            height: len + r * 2
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: root.color
                strokeWidth: -1
                strokeColor: "transparent"
                // stem from the edge, widening into a round drop
                PathSvg {
                    readonly property real c: drip.r + 1
                    readonly property real hw: drip.w / 2
                    path: `M ${c - hw - 1.2} 0 L ${c + hw + 1.2} 0 Q ${c + hw} 1.5 ${c + hw} 3 L ${c + hw} ${drip.len} C ${c + drip.r} ${drip.len} ${c + drip.r} ${drip.len + drip.r * 1.9} ${c} ${drip.len + drip.r * 1.9} C ${c - drip.r} ${drip.len + drip.r * 1.9} ${c - drip.r} ${drip.len} ${c - hw} ${drip.len} L ${c - hw} 3 Q ${c - hw} 1.5 ${c - hw - 1.2} 0 Z`
                }
            }
        }
    }
}
