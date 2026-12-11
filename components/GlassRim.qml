import QtQuick
import qs.themes

// The glass material's edge: a thin rim all round and a soft light along
// the top, like light catching the edge of a pane. Put it inside a
// surface and give it the surface's radius; it draws nothing when the
// material is solid.
Item {
    id: root

    property real radius: 0
    // The 1 px rim; off where the surface draws its own outline (the island).
    property bool rim: true

    objectName: "glassRim"
    anchors.fill: parent
    visible: Theme.glass

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, root.radius - 1)
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Theme.alpha(Theme.colors.onSurface, Theme.material.highlight)
            }
            GradientStop {
                position: Math.min(1, 28 / Math.max(1, root.height))
                color: Theme.alpha(Theme.colors.onSurface, 0)
            }
        }
    }
    Rectangle {
        visible: root.rim
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, Theme.material.rim)
    }
}
