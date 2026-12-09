import QtQuick
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar

// Volume: scroll to change, middle-click to mute, click for devices.
BarButton {
    horizontalPadding: Theme.spacing.sm
    spacing: 4
    tooltip: Audio.ready ? `${Audio.nodeName(Audio.sink)}\nVolume ${Math.round(Audio.volume * 100)}%` + (Audio.muted ? " (muted)" : "") : "No audio output"

    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton)
            Audio.toggleMute();
        else
            ShellState.toggleControlCenter("audio");
    }
    onWheel: event => Audio.changeVolume(event.angleDelta.y > 0 ? 0.05 : -0.05)

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        icon: Audio.icon
        size: 19
        filled: true
        color: Audio.muted ? Theme.colors.onSurfaceVariant : Theme.colors.onSurface
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        visible: Audio.ready
        text: Math.round(Audio.volume * 100)
        font.pixelSize: Theme.font.label
        font.weight: Font.DemiBold
        font.features: ({
                "tnum": 1
            })
        color: Theme.colors.onSurfaceVariant
    }
}
