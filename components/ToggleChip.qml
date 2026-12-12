import QtQuick
import qs.themes

// Compact on/off setting without a detail page: icon over a short label.
// `inline` puts the icon beside the label on a 32 px control, to sit on one
// line with buttons, fields and dropdowns.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property string tooltip: ""
    property bool active: false
    property bool inline: false

    signal toggled

    activeFocusOnTab: visible && enabled
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.toggled();
            event.accepted = true;
        }
    }
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: active
    Accessible.onToggleAction: root.toggled()
    Accessible.onPressAction: root.toggled()
    FocusRing {}

    implicitHeight: inline ? 32 : 56
    implicitWidth: inline ? side.implicitWidth + 2 * Theme.spacing.md : 0
    radius: Theme.shape.medium
    scale: layer.pressScale
    Behavior on scale {
        PressMotion {}
    }
    color: active ? Theme.colors.surfaceContainerHighest : Theme.colors.surfaceContainer
    border.width: 1
    border.color: Theme.hairline(active ? 0.10 : 0.06)

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.fast
        }
    }

    Column {
        id: stack
        visible: !root.inline
        anchors.centerIn: parent
        spacing: Theme.spacing.xs

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: root.icon
            size: 18
            color: root.active ? Theme.colors.accent : Theme.colors.onSurfaceVariant
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            font.pixelSize: Theme.font.small
            color: root.active ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
        }
    }

    Row {
        id: side
        visible: root.inline
        anchors.centerIn: parent
        spacing: Theme.spacing.sm

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            icon: root.icon
            size: 16
            color: root.active ? Theme.colors.accent : Theme.colors.onSurfaceVariant
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            font.pixelSize: Theme.font.label
            color: root.active ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
        }
    }

    StateLayer {
        id: layer
        onClicked: root.toggled()
    }

    Tooltip {
        text: root.tooltip
        target: layer
    }
}
