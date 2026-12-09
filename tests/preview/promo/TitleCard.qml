import QtQuick
import qs.components.mascot
import qs.themes

// Full-screen title / outro card with the SxM cat.
Rectangle {
    id: root

    property bool shown: false
    property string title: "SxMshell"
    property string subtitle: ""
    property string footer: ""
    property alias cat: cat

    anchors.fill: parent
    color: "#0d070b"
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.duration(500)
            easing.type: Easing.InOutQuad
        }
    }

    Rectangle {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -60
        width: 900
        height: 900
        radius: 450
        opacity: 0.22
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.colors.primary }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 26

        Mascot {
            id: cat

            anchors.horizontalCenter: parent.horizontalCenter
            size: 280
            bodyColor: "#ffffff"
            eyeColor: "#0d070b"
            animated: true
            scale: root.shown ? 1 : 0.7
            Behavior on scale {
                NumberAnimation {
                    duration: Theme.duration(700)
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.8
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.title
            color: "#ffffff"
            font.family: Theme.font.family
            font.pixelSize: 96
            font.weight: Font.Black
            font.letterSpacing: -2
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text !== ""
            text: root.subtitle
            color: "#e9c9d2"
            font.family: Theme.font.family
            font.pixelSize: 30
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text !== ""
            text: root.footer
            color: Theme.colors.accent
            font.family: Theme.font.mono
            font.pixelSize: 26
        }
    }
}
