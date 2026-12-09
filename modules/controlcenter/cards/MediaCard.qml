import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.themes

Card {
    readonly property bool active: Media.active

    implicitHeight: 84
    level: 1
    clip: true

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacing.sm + 2
        spacing: Theme.spacing.md

        Rectangle {
            Layout.preferredWidth: 64
            Layout.preferredHeight: 64
            radius: Theme.shape.medium
            color: Theme.colors.tertiaryContainer
            clip: true

            Icon {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                icon: "music_note"
                size: 28
                color: Theme.colors.onTertiaryContainer
            }
            Image {
                id: art
                anchors.fill: parent
                source: Media.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            StyledText {
                Layout.fillWidth: true
                text: Media.title
                font.weight: Font.DemiBold
            }
            StyledText {
                Layout.fillWidth: true
                text: Media.artist
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
            }
        }

        IconButton {
            icon: "skip_previous"
            size: 34
            onClicked: Media.previous()
        }
        IconButton {
            icon: Media.playing ? "pause" : "play_arrow"
            size: 40
            toggled: true
            onClicked: Media.togglePlaying()
        }
        IconButton {
            icon: "skip_next"
            size: 34
            onClicked: Media.next()
        }
    }
}
