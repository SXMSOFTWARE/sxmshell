import QtQuick
import qs.components.mascot
import qs.themes

// Gallery of the mascot's moods and badge states.
Rectangle {
    id: root

    property int grabAt: 900

    function run() {
        first.blink();
        dripper.drip();
        twitcher.twitchEar("left");
    }

    x: 160
    y: 300
    width: 1600
    height: 360
    radius: 28
    color: Theme.colors.surfaceContainer

    Row {
        anchors.centerIn: parent
        spacing: 48

        Repeater {
            model: ["idle", "curious", "sleepy", "tired", "happy", "alert"]

            Column {
                id: cell

                required property string modelData
                spacing: 12

                Mascot {
                    size: 150
                    mood: cell.modelData
                    animated: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: cell.modelData
                    color: Theme.colors.onSurfaceVariant
                    font.pixelSize: 16
                }
            }
        }
        Mascot {
            id: first
            size: 150
            count: 3
        }
        Mascot {
            id: dripper
            size: 150
            count: 12
        }
        Mascot {
            id: twitcher
            size: 80
            lookAt: Qt.point(1, -1)
        }
    }
}
