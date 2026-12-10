pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.components
import qs.themes

// A value that opens its list in a popup over the page, so the row it sits
// in keeps its height.
//   Dropdown { options: ["a", "b"]; value: "a"; onPicked: v => ... }
Item {
    id: root

    property var options: []
    property string value: ""
    property bool mono: true
    property bool expanded: false
    // Shown for each option; defaults to the option itself.
    property var label: v => v
    signal picked(string value)

    width: 220
    implicitHeight: 32
    height: 32

    Rectangle {
        anchors.fill: parent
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

    Popup {
        id: popup

        objectName: "dropdownPopup"
        y: root.height + 4
        width: root.width
        height: Math.min(list.contentHeight, 260) + 8
        padding: 4
        visible: root.expanded
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        onClosed: root.expanded = false

        background: Rectangle {
            radius: Theme.shape.medium
            color: Theme.colors.surfaceContainerHighest
            border.width: 1
            border.color: Theme.alpha(Theme.colors.onSurface, 0.12)
        }

        contentItem: ListView {
            id: list
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: root.expanded ? root.options : []

            delegate: Rectangle {
                id: option
                required property string modelData
                width: ListView.view.width
                height: 28
                radius: Theme.shape.small
                color: modelData === root.value ? Theme.colors.surfaceContainerHigh : "transparent"

                StyledText {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.sm
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.label(option.modelData)
                    elide: Text.ElideRight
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
}
