import QtQuick
import qs.components
import qs.services
import qs.themes

// Reference widget for the upcoming desktop widget host.
// Widgets receive their per-instance settings through `settings`.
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
            font.pixelSize: Theme.font.display * 1.6
            font.weight: Font.Medium
            color: Theme.colors.onSurface
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.format("dddd, d MMMM")
            font.pixelSize: Theme.font.headline
            color: Theme.colors.primary
        }
    }
}
