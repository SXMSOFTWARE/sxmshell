import QtQuick
import qs.themes

// Compact on/off setting without a detail page: icon over a short label.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property string tooltip: ""
    property bool active: false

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

    implicitHeight: 56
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

    StateLayer {
        id: layer
        onClicked: root.toggled()
    }

    Tooltip {
        text: root.tooltip
        target: layer
    }
}
