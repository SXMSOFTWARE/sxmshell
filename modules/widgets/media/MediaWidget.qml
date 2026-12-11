import QtQuick
import qs.components
import qs.services
import qs.themes

// The current player: cover, title, artist, previous / play / next.
Item {
    id: root

    property var settings: ({})

    implicitWidth: 336
    implicitHeight: 112

    Rectangle {
        id: cover
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theme.spacing.lg
        width: root.height - 2 * Theme.spacing.lg
        height: width
        radius: Theme.shape.medium
        color: Theme.colors.surfaceContainerHighest
        clip: true

        Image {
            anchors.fill: parent
            source: Media.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            // Covers can be thousands of pixels wide; decode them small.
            sourceSize: Qt.size(256, 256)
            visible: status === Image.Ready
        }
        Icon {
            anchors.centerIn: parent
            visible: Media.artUrl === ""
            icon: "music_note"
            size: 24
            color: Theme.colors.onSurfaceVariant
        }
    }

    Column {
        anchors.left: cover.right
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacing.lg
        anchors.rightMargin: Theme.spacing.lg
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing.xs

        StyledText {
            width: parent.width
            text: Media.title
            elide: Text.ElideRight
            font.weight: Font.Medium
            color: Theme.colors.onSurface
        }
        StyledText {
            width: parent.width
            text: Media.artist
            elide: Text.ElideRight
            font.pixelSize: Theme.font.small
            color: Theme.colors.onSurfaceVariant
        }
        Row {
            spacing: Theme.spacing.xs
            visible: Media.active
            IconButton {
                icon: "skip_previous"
                onClicked: Media.previous()
            }
            IconButton {
                icon: Media.playing ? "pause" : "play_arrow"
                onClicked: Media.togglePlaying()
            }
            IconButton {
                icon: "skip_next"
                onClicked: Media.next()
            }
        }
    }
}
