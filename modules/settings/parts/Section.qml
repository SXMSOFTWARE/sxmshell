import QtQuick
import QtQuick.Layouts
import qs.components
import qs.themes

// A titled group of setting rows on one card. Rows draw the hairlines
// between themselves.
ColumnLayout {
    id: root

    property string title: ""
    property string note: ""
    default property alias rows: body.data

    Layout.fillWidth: true
    spacing: Theme.spacing.sm

    StyledText {
        visible: root.title !== ""
        text: root.title
        font.weight: Font.Medium
        color: Theme.colors.onSurface
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: body.implicitHeight
        radius: Theme.shape.large
        color: Theme.colors.surfaceContainer
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.06)

        Column {
            id: body
            width: parent.width
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: root.note !== ""
        text: root.note
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.small
        color: Theme.colors.outline
    }
}
