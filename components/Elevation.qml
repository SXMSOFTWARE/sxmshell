import QtQuick
import QtQuick.Effects
import qs.themes

// Soft drop shadow behind a shape. Put it as a sibling *before* the shape:
//   Elevation { target: card }  Rectangle { id: card ... }
// Intensity follows config theme.shadow (0 disables it).
RectangularShadow {
    property Item target

    anchors.fill: target
    radius: target?.radius ?? 0
    blur: 24
    spread: 0
    offset.y: 6
    color: Theme.elevation.color
    visible: Theme.elevation.intensity > 0 && (target?.visible ?? false)
    opacity: target?.opacity ?? 1
    scale: target?.scale ?? 1
}
