import QtQuick
import qs.components
import qs.themes

// Small name label shown next to a hovered dock icon.
Rectangle {
    id: root

    property Item target
    property bool shown: false
    property string position: "bottom"

    property alias text: label.text

    parent: target
    z: 10
    width: label.implicitWidth + 16
    height: 26
    radius: Theme.shape.small
    color: Theme.colors.inverseSurface
    opacity: shown && text !== "" ? 1 : 0
    visible: opacity > 0

    x: position === "left" ? target.width + 14 : position === "right" ? -width - 14 : (target.width - width) / 2
    y: position === "bottom" ? -height - 12 : (target.height - height) / 2

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.anim.fast
        }
    }

    StyledText {
        id: label
        anchors.centerIn: parent
        font.pixelSize: Theme.font.label
        font.weight: Font.Medium
        color: Theme.colors.inverseOnSurface
    }
}
