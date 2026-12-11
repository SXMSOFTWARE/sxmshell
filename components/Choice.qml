pragma ComponentBehavior: Bound

import QtQuick
import qs.themes

// Segmented choice: one track, the picked option on a raised step.
//   Choice { options: [{ id: "dark", label: "Dark" }, ...]; value: ...; onPicked: id => ... }
Rectangle {
    id: root

    property var options: []
    property string value: ""
    signal picked(string id)

    // Keyboard: Tab reaches it, Left/Right pick the neighbour.
    activeFocusOnTab: visible && enabled
    function stepBy(d) {
        const i = options.findIndex(o => o.id === value);
        const n = Math.max(0, Math.min(options.length - 1, (i < 0 ? 0 : i) + d));
        if (options[n] && options[n].id !== value)
            picked(options[n].id);
    }
    Keys.onLeftPressed: stepBy(-1)
    Keys.onRightPressed: stepBy(1)
    Accessible.role: Accessible.ComboBox
    Accessible.name: (options.find(o => o.id === value) || {}).label || ""
    FocusRing {}

    implicitWidth: row.implicitWidth + 4
    implicitHeight: 32
    radius: Theme.shape.medium
    color: Theme.colors.surfaceContainerLow
    border.width: 1
    border.color: Theme.hairline(0.08)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: root.options

            Rectangle {
                id: opt

                required property var modelData
                readonly property bool selected: root.value === modelData.id

                width: Math.max(56, label.implicitWidth + 24)
                height: 28
                radius: Theme.shape.small
                color: selected ? Theme.colors.surfaceContainerHighest : "transparent"
                border.width: selected ? 1 : 0
                border.color: Theme.hairline(0.10)

                StyledText {
                    id: label
                    anchors.centerIn: parent
                    text: opt.modelData.label
                    font.pixelSize: Theme.font.label
                    color: opt.selected ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                }
                StateLayer {
                    onClicked: root.picked(opt.modelData.id)
                }
            }
        }
    }
}
