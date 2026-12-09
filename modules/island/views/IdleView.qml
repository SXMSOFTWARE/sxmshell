import QtQuick
import qs.config
import qs.components
import qs.components.mascot
import qs.services
import qs.themes

// Idle: the clock (and the cat, when mascot.placement is "island").
Row {
    spacing: Theme.spacing.sm

    Mascot {
        id: cat

        anchors.verticalCenter: parent.verticalCenter
        visible: Config.mascot.enabled && Config.mascot.placement === "island"
        size: 22
        mood: CatMoments.mood
        count: CatMoments.unread
        animated: CatMoments.enabled

        Connections {
            target: CatMoments
            function onBlinkNow() {
                cat.blink();
            }
        }
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.time
        font.pixelSize: Theme.font.title
        font.weight: Font.Medium
        font.features: ({
                "tnum": 1
            })
        color: Theme.colors.onSurface
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: 4
        radius: 2
        color: Theme.colors.accent
    }

    // During a focus session the time left stands where the date was.
    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Focus.active ? "focus " + Focus.label : Time.date
        font.family: Focus.active ? Theme.font.mono : Theme.font.family
        font.weight: Font.Medium
        font.features: ({
                "tnum": 1
            })
        color: Theme.colors.onSurfaceVariant
    }
}
