import QtQuick
import qs.themes

// Material Symbols icon (font ligature), e.g. Icon { icon: "wifi" }.
// Browse names at https://fonts.google.com/icons
Text {
    id: root

    property string icon: ""
    property real size: 20
    property bool filled: false
    property int weight: 300

    text: icon
    color: Theme.colors.onSurface
    font.family: Theme.font.icon
    font.pixelSize: Math.round(size)
    font.weight: weight
    font.variableAxes: ({
            "FILL": filled ? 1 : 0,
            "wght": weight,
            "opsz": Math.max(20, Math.min(48, size))
        })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.medium
        }
    }
}
