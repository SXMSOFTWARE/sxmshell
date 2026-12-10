import QtQuick
import qs.themes

// An application's icon, or its first letter on a tile when the icon theme
// has no icon for it (instead of Qt's magenta "missing" texture).
Item {
    id: root

    property string source: ""
    property string name: ""

    Image {
        id: image
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.width * 2, root.height * 2)
        asynchronous: true
        smooth: true
        mipmap: true
    }

    Rectangle {
        anchors.fill: parent
        visible: image.status !== Image.Ready
        radius: width * 0.28
        color: Theme.colors.surfaceContainerHighest

        StyledText {
            anchors.centerIn: parent
            text: (root.name.trim()[0] || "?").toUpperCase()
            font.pixelSize: Math.round(root.height * 0.46)
            font.weight: Font.DemiBold
            color: Theme.colors.onSurfaceVariant
        }
    }
}
