pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.components.icons
import qs.themes

// Layout and identity pickers. Both apply live.
Card {
    id: root

    implicitHeight: col.implicitHeight + Theme.spacing.md * 2
    level: 0

    component Segmented: RowLayout {
        id: seg

        property var options: []
        property string value: ""
        signal picked(string id)

        Layout.fillWidth: true
        spacing: 2

        Repeater {
            model: seg.options

            Rectangle {
                id: opt

                required property var modelData
                required property int index
                readonly property bool selected: seg.value === modelData.id
                readonly property bool first: index === 0
                readonly property bool last: index === seg.options.length - 1

                Layout.fillWidth: true
                Layout.preferredHeight: 34
                radius: Theme.shape.small
                topLeftRadius: first ? height / 2 : Theme.shape.small
                bottomLeftRadius: first ? height / 2 : Theme.shape.small
                topRightRadius: last ? height / 2 : Theme.shape.small
                bottomRightRadius: last ? height / 2 : Theme.shape.small
                color: selected ? Theme.colors.secondaryContainer : Theme.colors.surfaceContainerHigh

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.anim.fast
                    }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: Theme.spacing.xs

                    IdentityIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: opt.selected
                        cat: "paw"
                        material: "check"
                        size: 14
                        color: Theme.colors.onSecondaryContainer
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: opt.modelData.label
                        font.pixelSize: Theme.font.label
                        font.weight: opt.selected ? Font.DemiBold : Font.Normal
                        color: opt.selected ? Theme.colors.onSecondaryContainer : Theme.colors.onSurfaceVariant
                    }
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: seg.picked(opt.modelData.id)
                }
            }
        }
    }

    ColumnLayout {
        id: col

        anchors.fill: parent
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            IdentityIcon {
                cat: "cat-face"
                material: "dashboard"
                size: 18
                color: Theme.colors.primary
            }
            StyledText {
                Layout.fillWidth: true
                text: "Layout"
                font.weight: Font.DemiBold
            }
        }

        Segmented {
            options: [
                { id: "catisland", label: "Cat Island" },
                { id: "islands", label: "Islands" }
            ]
            value: LayoutManager.id
            onPicked: id => Config.layout.id = id
        }

        StyledText {
            Layout.topMargin: Theme.spacing.xs
            text: "SxM identity"
            font.pixelSize: Theme.font.small
            color: Theme.colors.onSurfaceVariant
        }

        Segmented {
            options: [
                { id: "off", label: "Off" },
                { id: "subtle", label: "Subtle" },
                { id: "full", label: "Full" }
            ]
            value: Config.identity.intensity
            onPicked: id => Config.identity.intensity = id
        }
    }
}
