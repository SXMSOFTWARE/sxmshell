import QtQuick
import QtQuick.Shapes
import qs.themes

// The Cat Island silhouette: a rounded body with two cat ears rising from
// its top edge (the left one a touch taller, like the logo). One path, so
// it morphs as w/h animate. The item's origin is the ear tips' line; the
// body starts `bodyTop` below it.
Shape {
    id: root

    property real w: 200
    property real h: 34
    property real radius: Math.min(h / 2, Theme.shape.extraLarge)
    property bool ears: true
    property real earHeight: 14
    property color color: Theme.colors.panel
    property color strokeColor: Theme.alpha(Theme.colors.outlineVariant, 0.55)

    readonly property real bodyTop: ears ? earHeight : 0

    function earPath(cx, tall) {
        const t = bodyTop, hw = 13, tip = t - tall;
        return ` L ${cx - hw} ${t} L ${cx - 2.5} ${tip + 3} Q ${cx - 1} ${tip} ${cx + 0.5} ${tip + 2.5} L ${cx + hw} ${t}`;
    }

    readonly property string d: {
        const t = bodyTop, r = Math.min(radius, h / 2, w / 2), b = t + h;
        let p = `M ${r} ${t}`;
        if (ears && w > 120) {
            p += earPath(w * 0.28, earHeight);
            p += earPath(w * 0.72, earHeight - 1.5);
        }
        p += ` L ${w - r} ${t} Q ${w} ${t} ${w} ${t + r} L ${w} ${b - r} Q ${w} ${b} ${w - r} ${b}`;
        p += ` L ${r} ${b} Q 0 ${b} 0 ${b - r} L 0 ${t + r} Q 0 ${t} ${r} ${t} Z`;
        return p;
    }

    width: w
    height: bodyTop + h
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: root.color
        strokeColor: root.strokeColor
        strokeWidth: 1
        joinStyle: ShapePath.RoundJoin
        PathSvg {
            path: root.d
        }
    }
}
