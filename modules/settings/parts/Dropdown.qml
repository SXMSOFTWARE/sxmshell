pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.themes

// A value that opens into its list in place (no popup window).
//   Dropdown { options: ["a", "b"]; value: "a"; onPicked: v => ... }
Column {
    id: root

    property var options: []
    property string value: ""
    property bool mono: true
    property bool expanded: false
    // Shown for each option; defaults to the option itself.
    property var label: v => v
    signal picked(string value)

    spacing: 2
    width: 220

    Rectangle {
        width: parent.width
        height: 32
        radius: Theme.shape.medium
        color: Theme.colors.surfaceContainerHighest
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, root.expanded ? 0.16 : 0.08)

        StyledText {
            anchors.left: parent.left
            anchors.right: chevron.left
            anchors.leftMargin: Theme.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            text: root.label(root.value)
            elide: Text.ElideRight
            font.family: root.mono ? Theme.font.mono : Theme.font.family
            font.pixelSize: Theme.font.label
        }
        Icon {
            id: chevron
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacing.sm
            anchors.verticalCenter: parent.verticalCenter
            icon: root.expanded ? "expand_less" : "expand_more"
            size: 18
            color: Theme.colors.onSurfaceVariant
        }
        StateLayer {
            onClicked: root.expanded = !root.expanded
        }
    }

    Repeater {
        model: root.expanded ? root.options : []

        Rectangle {
            id: option
            required property string modelData
            width: root.width
            height: 28
            radius: Theme.shape.small
            color: modelData === root.value ? Theme.colors.surfaceContainerHigh : "transparent"

            StyledText {
                anchors.left: parent.left
                anchors.leftMargin: Theme.spacing.md
                anchors.verticalCenter: parent.verticalCenter
                text: root.label(option.modelData)
                font.family: root.mono ? Theme.font.mono : Theme.font.family
                font.pixelSize: Theme.font.label
                color: option.modelData === root.value ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
            }
            StateLayer {
                onClicked: {
                    root.expanded = false;
                    root.picked(option.modelData);
                }
            }
        }
    }
}
