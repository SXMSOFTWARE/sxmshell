import QtQuick
import qs.components
import qs.services
import qs.themes

// Now playing. Compact: art + title + play/pause. Expanded: large art,
// title/artist, progress and controls.
Item {
    id: root

    property bool expanded: false
    readonly property real length: Media.player?.length ?? 0
    property real position: Media.player?.position ?? 0

    implicitWidth: (expanded ? 420 : 380) - 2 * Theme.spacing.lg
    implicitHeight: expanded ? 120 : 26

    // Mpris position does not notify on its own: poll while visible+expanded.
    Timer {
        running: root.expanded && root.visible && Media.playing
        interval: 1000
        repeat: true
        onTriggered: root.position = Media.player?.position ?? 0
    }

    Rectangle {
        id: art

        width: root.expanded ? 100 : 26
        height: width
        radius: root.expanded ? Theme.shape.large : width / 2
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.colors.primaryContainer
        clip: true

        Icon {
            anchors.centerIn: parent
            visible: cover.status !== Image.Ready
            icon: "music_note"
            size: parent.width * 0.55
            filled: true
            color: Theme.colors.onPrimaryContainer
        }
        Image {
            id: cover
            anchors.fill: parent
            source: Media.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
        }
    }

    // Compact
    Row {
        visible: !root.expanded
        anchors.left: art.right
        anchors.leftMargin: Theme.spacing.sm
        anchors.right: playSmall.left
        anchors.rightMargin: Theme.spacing.sm
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing.xs

        StyledText {
            width: Math.min(implicitWidth, parent.width * 0.62)
            text: Media.title
            textFormat: Text.PlainText
            font.weight: Font.Bold
            color: Theme.colors.onSurface
            elide: Text.ElideRight
        }
        StyledText {
            width: Math.min(implicitWidth, parent.width * 0.38)
            text: Media.artist ? "· " + Media.artist : ""
            textFormat: Text.PlainText
            color: Theme.colors.onSurfaceVariant
            elide: Text.ElideRight
        }
    }

    IconButton {
        id: playSmall
        visible: !root.expanded
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        size: 28
        icon: Media.playing ? "pause" : "play_arrow"
        filledIcon: true
        onClicked: Media.togglePlaying()
    }

    // Expanded
    Column {
        visible: root.expanded
        anchors.left: art.right
        anchors.leftMargin: Theme.spacing.lg
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing.xs

        StyledText {
            width: parent.width
            text: Media.title
            textFormat: Text.PlainText
            font.pixelSize: Theme.font.title
            font.weight: Font.Bold
            color: Theme.colors.onSurface
            elide: Text.ElideRight
        }
        StyledText {
            width: parent.width
            text: Media.artist
            textFormat: Text.PlainText
            color: Theme.colors.onSurfaceVariant
            elide: Text.ElideRight
        }
        MiniBar {
            width: parent.width
            height: 4
            visible: root.length > 0
            value: root.length > 0 ? root.position / root.length : 0
            fill: Theme.colors.accent
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacing.sm

            IconButton {
                size: 34
                icon: "skip_previous"
                enabled: Media.player?.canGoPrevious ?? false
                onClicked: Media.previous()
            }
            IconButton {
                size: 40
                icon: Media.playing ? "pause" : "play_arrow"
                toggled: true
                onClicked: Media.togglePlaying()
            }
            IconButton {
                size: 34
                icon: "skip_next"
                enabled: Media.player?.canGoNext ?? false
                onClicked: Media.next()
            }
        }
    }
}
