import QtQuick
import qs.config
import qs.core
import qs.components.mascot
import qs.services
import qs.themes

// The SxM cat as the dock's launcher button. It blinks with the other cats,
// twitches an ear when a notification arrives, gets curious on hover and
// drips while something loads.
Item {
    id: root

    property int size: 44
    property string position: "bottom"
    property string label: "Applications"

    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: Theme.shape.medium
        color: ShellState.launcherOpen ? Theme.colors.primary : Theme.alpha(Theme.colors.primaryContainer, mouse.containsMouse ? 0.9 : 0.55)
        scale: mouse.containsMouse ? 1.08 : 1

        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: Theme.anim.medium
            }
        }
    }

    Mascot {
        id: cat

        anchors.centerIn: parent
        anchors.verticalCenterOffset: 1
        size: root.size * 0.78
        mood: mouse.containsMouse && Config.mascot.moments.hover && CatMoments.mood === "idle" ? "curious" : CatMoments.mood
        count: 0
        dripping: CatMoments.loading && CatMoments.enabled
        animated: CatMoments.enabled
        bodyColor: ShellState.launcherOpen ? Theme.colors.onPrimary : Theme.colors.onSurface
        eyeColor: ShellState.launcherOpen ? Theme.colors.primary : Theme.colors.surface
    }

    Connections {
        target: CatMoments
        function onBlinkNow() {
            cat.blink();
        }
        function onTwitch() {
            cat.twitchEar("left");
        }
    }

    DockLabel {
        target: root
        text: root.label
        shown: mouse.containsMouse
        position: root.position
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: if (containsMouse && Config.mascot.moments.hover) cat.twitchEar("right")
        onClicked: ShellState.toggleLauncher()
    }
}
