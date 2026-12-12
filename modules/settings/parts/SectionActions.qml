import QtQuick
import qs.components
import qs.themes

// Buttons on their own line inside a Section's card: on the same left edge
// as the row labels, padded like a row, with the row hairline above. Without
// it a loose button sits flush against the card's edge. Buttons wrap when
// they don't fit on one line.
//   Section { SettingRow {…} SectionActions { TextButton {…} TextButton {…} } }
Item {
    id: root

    default property alias actions: line.data

    width: parent ? parent.width : 0
    implicitHeight: line.implicitHeight + 2 * Theme.spacing.md

    Hairline {
        visible: root.y > 0
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacing.lg
    }

    Flow {
        id: line
        x: Theme.spacing.lg
        y: Theme.spacing.md
        width: root.width - 2 * Theme.spacing.lg
        spacing: Theme.spacing.sm
    }
}
