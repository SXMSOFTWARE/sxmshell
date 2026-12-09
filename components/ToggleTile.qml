import QtQuick
import QtQuick.Layouts
import qs.themes

// Control-center quick setting tile: icon, title, subtitle, optional chevron
// that opens a detail page.
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool hasDetails: false
    property bool unavailable: false

    signal toggled
    signal detailsRequested

    implicitHeight: 64
    radius: Theme.shape.large
    color: unavailable ? Theme.colors.surfaceContainer : active ? Theme.colors.primaryContainer : Theme.colors.surfaceContainerHigh
    opacity: unavailable ? 0.55 : 1

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.medium
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: Theme.spacing.xs
        spacing: Theme.spacing.md

        Rectangle {
            Layout.preferredWidth: 38
            Layout.preferredHeight: 38
            radius: width / 2
            color: root.active ? Theme.colors.primary : Theme.colors.surfaceContainerHighest

            Behavior on color {
                ColorAnimation {
                    duration: Theme.anim.medium
                }
            }

            Icon {
                anchors.centerIn: parent
                icon: root.icon
                size: 20
                filled: root.active
                color: root.active ? Theme.colors.onPrimary : Theme.colors.onSurfaceVariant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: Theme.font.body
                font.weight: Font.DemiBold
                color: root.active ? Theme.colors.onPrimaryContainer : Theme.colors.onSurface
            }
            StyledText {
                Layout.fillWidth: true
                text: root.subtitle
                visible: text !== ""
                font.pixelSize: Theme.font.small
                color: root.active ? Theme.colors.onPrimaryContainer : Theme.colors.onSurfaceVariant
                opacity: 0.85
            }
        }

        Item {
            visible: root.hasDetails
            Layout.preferredWidth: 32
            Layout.fillHeight: true
        }
    }

    StateLayer {
        anchors.rightMargin: root.hasDetails ? 36 : 0
        disabled: root.unavailable
        tint: root.active ? Theme.colors.onPrimaryContainer : Theme.colors.onSurface
        onClicked: root.toggled()
    }

    // Separate hit area for the detail page chevron.
    Rectangle {
        visible: root.hasDetails
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 6
        width: 30
        radius: Theme.shape.medium
        color: "transparent"

        Icon {
            anchors.centerIn: parent
            icon: "chevron_right"
            size: 20
            color: root.active ? Theme.colors.onPrimaryContainer : Theme.colors.onSurfaceVariant
        }

        StateLayer {
            disabled: root.unavailable
            tint: root.active ? Theme.colors.onPrimaryContainer : Theme.colors.onSurface
            onClicked: root.detailsRequested()
        }
    }
}
