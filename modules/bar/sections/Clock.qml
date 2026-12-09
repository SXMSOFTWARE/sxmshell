import QtQuick
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar

BarButton {
    tooltip: Time.format("dddd, d MMMM yyyy")
    spacing: Theme.spacing.sm

    onClicked: ShellState.toggleControlCenter("main")

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.time
        font.pixelSize: Theme.font.title
        font.weight: Font.Bold
        font.features: ({
                "tnum": 1
            })
        color: Theme.colors.onSurface
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: 4
        radius: 2
        color: Theme.colors.primary
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.date
        font.weight: Font.Medium
        color: Theme.colors.onSurfaceVariant
    }
}
