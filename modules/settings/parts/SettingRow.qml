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

    ColumnLayout {
        id: text
        anchors.left: parent.left
        anchors.right: root.stacked ? parent.right : slot.left
        anchors.leftMargin: Theme.spacing.lg
        anchors.rightMargin: Theme.spacing.lg
        anchors.top: root.stacked ? parent.top : undefined
        anchors.topMargin: Theme.spacing.md
        anchors.verticalCenter: root.stacked ? undefined : parent.verticalCenter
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
        anchors.right: root.stacked ? undefined : parent.right
        anchors.rightMargin: Theme.spacing.lg
        anchors.left: root.stacked ? parent.left : undefined
        anchors.leftMargin: Theme.spacing.lg
        anchors.top: root.stacked ? text.bottom : undefined
        anchors.topMargin: Theme.spacing.sm
        anchors.verticalCenter: root.stacked ? undefined : parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
        onWidthChanged: Qt.callLater(root.relayout)
    }
}
