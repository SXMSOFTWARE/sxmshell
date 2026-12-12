import QtQuick
import QtQuick.Layouts
import qs.components
import qs.themes

// One setting row: label (and an optional line under it) on the left, the
// control on the right. When the controls are too wide to leave the label
// room (several buttons, long Turkish words), they move under the text, on
// the label's left edge, instead of squeezing the label into a sliver.
Item {
    id: root

    property string label: ""
    property string description: ""
    default property alias control: slot.data

    // Room the text wants beside the controls: its longest line, up to 200 px.
    readonly property real textWants: Math.min(200, Math.max(labelMetrics.advanceWidth, root.description !== "" ? descMetrics.advanceWidth : 0))
    // Set after layout settles rather than bound: as a binding it fed back
    // through the page's height and width (binding loop on every row).
    property bool stacked: false
    function relayout() {
        // Room the text would get beside the controls.
        const room = width - 3 * Theme.spacing.lg - slot.width;
        const s = slot.width > 0 && width > 0 && room < textWants;
        if (s !== stacked)
            stacked = s;
    }
    onWidthChanged: Qt.callLater(relayout)
    onTextWantsChanged: Qt.callLater(relayout)
    Component.onCompleted: relayout()

    // Screen readers: the row names the control inside it.
    Accessible.role: Accessible.Grouping
    Accessible.name: label
    Accessible.description: description

    width: parent ? parent.width : 0
    implicitHeight: stacked ? text.implicitHeight + slot.height + Theme.spacing.sm + 2 * Theme.spacing.md : Math.max(48, text.implicitHeight + 2 * Theme.spacing.md, slot.height + 2 * Theme.spacing.md)

    TextMetrics {
        id: labelMetrics
        font.family: Theme.font.family
        font.pixelSize: Theme.font.body
        text: root.label
    }
    TextMetrics {
        id: descMetrics
        font.family: Theme.font.family
        font.pixelSize: Theme.font.small
        text: root.description
    }

    Hairline {
        visible: root.y > 0
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacing.lg
    }

    // Placed with x/y rather than anchors that switch: for a moment the old
    // and the new anchor held together (top and verticalCenter, left and
    // right) and overwrote the size for good (a row of height -12).
    ColumnLayout {
        id: text
        x: Theme.spacing.lg
        y: root.stacked ? Theme.spacing.md : Math.round((root.height - height) / 2)
        width: Math.max(0, (root.stacked ? root.width : slot.x) - Theme.spacing.lg - x)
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
        x: root.stacked ? Theme.spacing.lg : root.width - width - Theme.spacing.lg
        y: root.stacked ? text.y + text.height + Theme.spacing.sm : Math.round((root.height - height) / 2)
        width: childrenRect.width
        height: childrenRect.height
        onWidthChanged: Qt.callLater(root.relayout)
    }
}
