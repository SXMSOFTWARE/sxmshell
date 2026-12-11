import QtQuick
import QtQuick.Layouts
import qs.components
import qs.themes

// One setting row: label (and an optional line under it) on the left, the
// control on the right.
Item {
    id: root

    property string label: ""
    property string description: ""
    default property alias control: slot.data

    // Screen readers: the row names the control inside it.
    Accessible.role: Accessible.Grouping
    Accessible.name: label
    Accessible.description: description

    width: parent ? parent.width : 0
    implicitHeight: Math.max(48, text.implicitHeight + 2 * Theme.spacing.md, slot.childrenRect.height + 2 * Theme.spacing.md)

    Hairline {
        visible: root.y > 0
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacing.lg
    }

    ColumnLayout {
        id: text
        anchors.left: parent.left
        anchors.right: slot.left
        anchors.leftMargin: Theme.spacing.lg
        anchors.rightMargin: Theme.spacing.lg
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        StyledText {
            Layout.fillWidth: true
            text: root.label
            color: Theme.colors.onSurface
        }
        StyledText {
            Layout.fillWidth: true
            visible: root.description !== ""
            text: root.description
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            font.pixelSize: Theme.font.small
            color: Theme.colors.onSurfaceVariant
        }
    }

    Item {
        id: slot
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing.lg
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
