import QtQuick
import QtQuick.Layouts
import qs.themes

// Quick setting with a detail page (Wi-Fi, Bluetooth): icon, title, state
// line, and a chevron that opens the page. Active = raised surface and the
// icon in the accent; nothing else changes colour.
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool hasDetails: false
    property bool unavailable: false

    signal toggled

    activeFocusOnTab: visible && enabled
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.toggled();
            event.accepted = true;
        }
    }
    Accessible.role: Accessible.CheckBox
    Accessible.name: title
    Accessible.checked: active
    Accessible.onToggleAction: root.toggled()
    Accessible.onPressAction: root.toggled()
    FocusRing {}
    signal detailsRequested

    implicitHeight: 52
    radius: Theme.shape.medium
    scale: layer.pressScale
    Behavior on scale {
        PressMotion {}
    }
    color: active ? Theme.colors.surfaceContainerHighest : Theme.colors.surfaceContainer
    border.width: 1
    border.color: Theme.hairline(active ? 0.10 : 0.06)
    opacity: unavailable ? 0.5 : 1

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.fast
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: root.hasDetails ? 0 : Theme.spacing.md
        spacing: Theme.spacing.sm

        Icon {
            Layout.preferredWidth: 20
            icon: root.icon
            size: 18
            color: root.active ? Theme.colors.accent : Theme.colors.onSurfaceVariant
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: Theme.font.body
                font.weight: Font.Medium
                color: Theme.colors.onSurface
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                text: root.subtitle
                visible: text !== ""
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
                elide: Text.ElideRight
            }
        }

        Item {
            visible: root.hasDetails
            Layout.preferredWidth: 32
            Layout.fillHeight: true
        }
    }

    StateLayer {
        id: layer
        anchors.rightMargin: root.hasDetails ? 32 : 0
        disabled: root.unavailable
        onClicked: root.toggled()
    }

    // Detail page: a separate hit area behind a hairline.
    Item {
        visible: root.hasDetails
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 32

        Hairline {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: parent.height - 2 * Theme.spacing.md
        }
        Icon {
            anchors.centerIn: parent
            icon: "chevron_right"
            size: 18
            color: Theme.colors.outline
        }
        StateLayer {
            radius: Theme.shape.medium
            disabled: root.unavailable
            onClicked: root.detailsRequested()
        }
    }
}
