import QtQuick
import qs.components
import qs.services
import qs.themes

// Volume / brightness level.
Row {
    spacing: Theme.spacing.md

    readonly property string icon: Osd.kind === "brightness" ? "brightness_6" : Osd.muted || Osd.value <= 0 ? "volume_off" : Osd.value < 0.5 ? "volume_down" : "volume_up"

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        icon: parent.icon
        size: 20
        filled: true
        color: Theme.colors.primary
    }

    MiniBar {
        anchors.verticalCenter: parent.verticalCenter
        width: 170
        height: 8
        value: Osd.muted ? 0 : Osd.value
        fill: Theme.colors.accent
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        text: Math.round(Osd.value * 100)
        horizontalAlignment: Text.AlignRight
        font.weight: Font.Bold
        font.features: ({
                "tnum": 1
            })
        color: Theme.colors.onSurface
    }
}
