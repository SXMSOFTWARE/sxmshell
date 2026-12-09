import QtQuick
import QtQuick.Controls
import qs.themes

// Themed tooltip that follows a MouseArea's hover state.
ToolTip {
    id: root

    property MouseArea target

    visible: text !== "" && target !== null && target.containsMouse
    delay: 600
    timeout: 4000

    contentItem: StyledText {
        text: root.text
        font.pixelSize: Theme.font.label
        color: Theme.colors.inverseOnSurface
    }
    background: Rectangle {
        color: Theme.colors.inverseSurface
        radius: Theme.shape.small
    }
}
