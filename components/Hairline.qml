import QtQuick
import qs.themes

// 1 px divider in the text colour at 8%.
Rectangle {
    implicitHeight: 1
    implicitWidth: 1
    color: Theme.alpha(Theme.colors.onSurface, 0.08)
}
