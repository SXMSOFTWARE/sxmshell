import QtQuick
import qs.config
import QtQuick.Layouts
import qs.components
import qs.services
import qs.themes

// Now playing: the album art (or a record when the player sends none),
// title, artist, position and the three controls.
Card {
    id: root

    readonly property bool active: Media.active
    readonly property real length: Media.player?.length ?? 0
    property real position: Media.player?.position ?? 0

    implicitHeight: 88
    level: 1
    radius: Theme.shape.large
    border.width: 1
    border.color: Theme.alpha(Theme.colors.onSurface, 0.06)

    // Mpris position does not notify on its own: poll while shown.
    Timer {
        running: root.visible && Media.playing
        interval: 1000
        repeat: true
        onTriggered: root.position = Media.player?.position ?? 0
    }

    function clock(s) {
        s = Math.max(0, Math.floor(s));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.md

        Item {
            Layout.preferredWidth: 64
            Layout.preferredHeight: 64

            // A record: grooves in the neutral ramp, a label in the accent.
            Rectangle {
                id: record
                anchors.fill: parent
                visible: art.status !== Image.Ready
                radius: width / 2
                color: Theme.colors.surfaceContainerLowest
                border.width: 1
                border.color: Theme.alpha(Theme.colors.onSurface, 0.08)

                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        anchors.centerIn: parent
                        width: record.width - 10 - index * 8
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.alpha(Theme.colors.onSurface, 0.05 + index * 0.01)
                    }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    radius: 11
                    color: Theme.colors.accent
                    Rectangle {
                        anchors.centerIn: parent
                        width: 4
                        height: 4
                        radius: 2
                        color: Theme.colors.surfaceContainerLowest
                    }
                }
                // Soft highlight across the vinyl.
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    rotation: -35
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.alpha(Theme.colors.onSurface, 0.07) }
                        GradientStop { position: 0.5; color: "transparent" }
                        GradientStop { position: 1; color: Theme.alpha(Theme.colors.onSurface, 0.03) }
                    }
                }
            }
            Image {
                id: art
                anchors.fill: parent
                source: Media.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                // Covers can be thousands of pixels wide; decode them small.
                sourceSize: Qt.size(256, 256)
                visible: status === Image.Ready
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: Media.title
                textFormat: Text.PlainText
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                text: Media.artist
                textFormat: Text.PlainText
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
                elide: Text.ElideRight
            }
            // Lyrics: the line being sung, the next one fainter.
            StyledText {
                objectName: "mediaLyric"
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacing.xs
                visible: Config.lyrics.enabled && Config.lyrics.card && Lyrics.line !== ""
                text: Lyrics.line
                textFormat: Text.PlainText
                font.weight: Font.Medium
                color: Theme.colors.accent
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                visible: Config.lyrics.enabled && Config.lyrics.card && Lyrics.line !== "" && Lyrics.nextLine !== ""
                text: Lyrics.nextLine
                textFormat: Text.PlainText
                font.pixelSize: Theme.font.small
                color: Theme.colors.outline
                elide: Text.ElideRight
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacing.sm
                visible: root.length > 0
                spacing: Theme.spacing.sm
                MiniBar {
                    Layout.fillWidth: true
                    value: root.length > 0 ? root.position / root.length : 0
                }
                Text {
                    text: root.clock(root.position) + " / " + root.clock(root.length)
                    color: Theme.colors.outline
                    font.family: Theme.font.mono
                    font.pixelSize: 11
                }
            }
        }

        Row {
            spacing: Theme.spacing.xs
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "skip_previous"
                size: 28
                iconSize: 18
                onClicked: Media.previous()
            }
            Rectangle {
                width: 36
                height: 36
                radius: Theme.shape.medium
                color: Theme.colors.onSurface
                Icon {
                    anchors.centerIn: parent
                    icon: Media.playing ? "pause" : "play_arrow"
                    size: 20
                    filled: true
                    color: Theme.colors.surface
                }
                StateLayer {
                    tint: Theme.colors.surface
                    onClicked: Media.togglePlaying()
                }
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "skip_next"
                size: 28
                iconSize: 18
                onClicked: Media.next()
            }
        }
    }
}
