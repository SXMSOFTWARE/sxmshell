import QtQuick
import qs.themes

// Rounded surface container.
Rectangle {
    property int level: 1   // 0 low .. 3 highest

    radius: Theme.shape.large
    color: level <= 0 ? Theme.colors.surfaceContainerLow : level === 1 ? Theme.colors.surfaceContainer : level === 2 ? Theme.colors.surfaceContainerHigh : Theme.colors.surfaceContainerHighest

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.medium
        }
    }
}
