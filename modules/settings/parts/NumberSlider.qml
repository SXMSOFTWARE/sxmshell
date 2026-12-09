import QtQuick
import qs.components
import qs.themes

// A number setting: 220 px slider with its value in mono.
//   Slider { from: 0; to: 20; stepSize: 1; value: Config.theme.radius; onMoved: Config.theme.radius = value }
StyledSlider {
    property var format: v => String(Math.round(v))

    implicitWidth: 240
    valueText: format(value)
    rightPadding: 48
}
