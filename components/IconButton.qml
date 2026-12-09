import QtQuick
import qs.themes
import qs.components.icons

// Round icon button. `toggled` fills it with the primary colour.
Rectangle {
    id: root

    property string icon: ""
    // Optional SxM cat icon used instead of `icon` (unless identity is off).
    property string cat: ""
    property real size: 36
    property real iconSize: size * 0.55
    property bool toggled: false
    property bool filledIcon: toggled
    property color baseColor: "transparent"
    property color iconColor: toggled ? Theme.colors.onPrimary : Theme.colors.onSurfaceVariant
    property alias hovered: layer.containsMouse
    property string tooltip: ""

    signal clicked(var mouse)

    implicitWidth: size
    implicitHeight: size
    radius: Math.min(width, height) / 2
    color: toggled ? Theme.colors.primary : baseColor

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.medium
        }
    }

    IdentityIcon {
        anchors.centerIn: parent
        cat: root.cat
        material: root.icon
        size: root.iconSize
        filled: root.filledIcon
        color: root.iconColor
    }

    StateLayer {
        id: layer
        tint: root.toggled ? Theme.colors.onPrimary : Theme.colors.onSurface
        onClicked: mouse => root.clicked(mouse)
    }

    Tooltip {
        target: layer
        text: root.tooltip
    }
}
