import QtQuick
import qs.components
import qs.services
import qs.themes

// Large clock and date. Settings: showSeconds, format.
Item {
    id: root

    property var settings: ({ showSeconds: false, format: "HH:mm" })

    implicitWidth: 360
    implicitHeight: 160

    Column {
        anchors.centerIn: parent
        spacing: Theme.spacing.xs

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.format(root.settings.format + (root.settings.showSeconds ? ":ss" : ""))
            font.pixelSize: Math.min(root.height * 0.45, root.width * 0.24)
            font.weight: Font.Medium
            font.features: ({
                    "tnum": 1
                })
            color: Theme.colors.onSurface
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.format("dddd, d MMMM")
            font.pixelSize: Theme.font.title
            color: Theme.colors.onSurfaceVariant
        }
    }
}
