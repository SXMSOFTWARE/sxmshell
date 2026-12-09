import QtQuick
import qs.components
import qs.components.mascot
import qs.services
import qs.themes

// The user's photo in a circle. Without one (or if it fails to load) the
// SxM cat stands in, or the initials when `cat` is false.
Item {
    id: root

    property real size: 64
    property bool cat: true
    property string mood: "idle"
    readonly property bool hasPhoto: photo.status === Image.Ready

    implicitWidth: size
    implicitHeight: size

    RoundedImage {
        id: photo
        anchors.fill: parent
        radius: width / 2
        cache: false
        source: Profile.avatarUrl
    }

    // Hairline ring so a photo with a dark edge still reads as a circle.
    Rectangle {
        anchors.fill: parent
        visible: root.hasPhoto
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.10)
    }

    Mascot {
        anchors.centerIn: parent
        visible: !root.hasPhoto && root.cat
        size: root.size
        mood: root.mood
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.hasPhoto && !root.cat
        radius: width / 2
        color: Theme.colors.surfaceContainerHigh
        Text {
            anchors.centerIn: parent
            text: Profile.initials
            color: Theme.colors.onSurface
            font.family: Theme.font.family
            font.pixelSize: root.size * 0.36
            font.weight: Font.Medium
        }
    }
}
