import QtQuick
import qs.themes

// Text with the theme's font and colour. Use instead of plain Text.
Text {
    color: Theme.colors.onSurface
    font.family: Theme.font.family
    font.pixelSize: Theme.font.body
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.medium
        }
    }
}
