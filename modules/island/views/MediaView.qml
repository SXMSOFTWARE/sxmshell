import QtQuick
import qs.config
import qs.components
import qs.core
import qs.services
import qs.themes

// Now playing. Compact: art, title, the levels and the clock, so the time
// stays in sight; a click on the island opens the player. Expanded: large
// art, title/artist, the clock, progress and controls. With
// bar.islandVisualizer, audio levels sit before the clock (compact) and
// along the bottom of the cover (expanded); cava runs only while they show.
Item {
    id: root

    property bool expanded: false
    readonly property real length: Media.player?.length ?? 0
    property real position: Media.player?.position ?? 0

    implicitWidth: (expanded ? 420 : 320) - 2 * Theme.spacing.lg
    implicitHeight: expanded ? 120 : 26

    readonly property bool lyricShown: Config.lyrics.enabled && Config.lyrics.island && Lyrics.line !== ""
    readonly property bool levelsShown: Config.bar.islandVisualizer && Media.playing && visible && Cava.available
    property bool holding: false
    function hold(on) {
        if (on === holding)
            return;
        holding = on;
        if (on)
            Cava.acquire();
        else
            Cava.release();
    }
    onLevelsShownChanged: hold(levelsShown)
    Component.onCompleted: hold(levelsShown)
    Component.onDestruction: hold(false)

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
        color: Theme.colors.surfaceContainerHighest
        clip: true

        Icon {
            anchors.centerIn: parent
            visible: cover.status !== Image.Ready
            icon: "music_note"
            size: parent.width * 0.5
            color: Theme.colors.onSurfaceVariant
        }
        Image {
            id: cover
            anchors.fill: parent
            source: Media.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            // Covers can be thousands of pixels wide; decode them small.
            sourceSize: Qt.size(512, 512)
            visible: status === Image.Ready
        }
        // Expanded: levels along the bottom of the cover, on a shade.
        Rectangle {
            visible: root.expanded && root.levelsShown
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 30
            color: Theme.alpha(Theme.colors.surface, 0.55)

            Spectrum {
                objectName: "islandSpectrumLarge"
                anchors.fill: parent
                anchors.margins: 6
                levels: Cava.levels
                count: 14
                look: "bars"
                tint: Theme.colors.onSurface
            }
        }
    }

    // Compact, while a lyric line is sung.
    StyledText {
        id: lyricSmall
        objectName: "islandLyric"
        visible: !root.expanded && root.lyricShown && width >= 48
        anchors.left: art.right
        anchors.leftMargin: Theme.spacing.sm
        anchors.right: levelsSmall.visible ? levelsSmall.left : clockSmall.left
        anchors.rightMargin: Theme.spacing.sm
        anchors.verticalCenter: parent.verticalCenter
        text: Lyrics.line
        textFormat: Text.PlainText
        font.weight: Font.Medium
        color: Theme.colors.onSurface
        elide: Text.ElideRight

        onTextChanged: lyricIn.restart()
        NumberAnimation {
            id: lyricIn
            target: lyricSmall
            property: "opacity"
            from: 0.2
            to: 1
            duration: Theme.anim.medium
        }
    }

    // Compact
    Row {
        // Squeezed by the bar, the island keeps art, levels and clock.
        visible: !root.expanded && !root.lyricShown && width >= 48
        anchors.left: art.right
        anchors.leftMargin: Theme.spacing.sm
        anchors.right: levelsSmall.visible ? levelsSmall.left : clockSmall.left
        anchors.rightMargin: Theme.spacing.sm
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing.xs

        StyledText {
            width: Math.min(implicitWidth, parent.width * 0.62)
            text: Media.title
            textFormat: Text.PlainText
            font.weight: Font.Medium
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

    Spectrum {
        id: levelsSmall
        objectName: "islandSpectrum"
        visible: !root.expanded && root.levelsShown
        anchors.right: clockSmall.left
        anchors.rightMargin: Theme.spacing.sm
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 16
        levels: Cava.levels
        count: 6
        look: "mirror"
        tint: Theme.colors.onSurfaceVariant
    }

    // The time stays in sight while music plays (the idle island's clock).
    StyledText {
        id: clockSmall
        objectName: "islandMediaClock"
        visible: !root.expanded
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: Time.time
        font.weight: Font.Medium
        font.features: ({
                "tnum": 1
            })
        color: Theme.colors.onSurface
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
            width: parent.width - clockLarge.width - Theme.spacing.sm
            text: Media.title
            textFormat: Text.PlainText
            font.pixelSize: Theme.font.title
            font.weight: Font.Medium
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
        StyledText {
            objectName: "islandLyricLarge"
            width: parent.width
            visible: root.lyricShown
            text: Lyrics.line
            textFormat: Text.PlainText
            font.weight: Font.Medium
            color: Theme.colors.accent
            elide: Text.ElideRight
        }
        MiniBar {
            width: parent.width
            height: 4
            visible: root.length > 0
            value: root.length > 0 ? root.position / root.length : 0
            fill: Theme.colors.onSurface
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacing.sm

            IconButton {
                size: Theme.size.control
                icon: "skip_previous"
                enabled: Media.player?.canGoPrevious ?? false
                onClicked: Media.previous()
            }
            IconButton {
                size: Theme.size.controlLg
                icon: Media.playing ? "pause" : "play_arrow"
                toggled: true
                onClicked: Media.togglePlaying()
            }
            IconButton {
                size: Theme.size.control
                icon: "skip_next"
                enabled: Media.player?.canGoNext ?? false
                onClicked: Media.next()
            }
        }
    }

    StyledText {
        id: clockLarge
        objectName: "islandMediaClockLarge"
        visible: root.expanded
        anchors.right: parent.right
        anchors.top: parent.top
        text: Time.time
        font.weight: Font.Medium
        font.features: ({
                "tnum": 1
            })
        color: Theme.colors.onSurfaceVariant
    }
}
