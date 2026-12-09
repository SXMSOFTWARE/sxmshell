import QtQuick
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar

// Optional (add "media" to a bar group): current track, click = play/pause.
BarButton {
    shown: Media.active
    spacing: Theme.spacing.sm
    tooltip: Media.title + (Media.artist ? "\n" + Media.artist : "")

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Media.next();
        else
            Media.togglePlaying();
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        icon: Media.playing ? "pause_circle" : "play_circle"
        size: 19
        filled: true
        color: Theme.colors.primary
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 200)
        text: Media.title + (Media.artist ? " · " + Media.artist : "")
        color: Theme.colors.onSurfaceVariant
    }
}
