import QtQuick
import qs.themes

// Text button on the control radius. `primary` = off-white fill.
Rectangle {
    id: root

    property string text: ""
    property string icon: ""
    property bool primary: false
    property bool busy: false
    signal clicked

    activeFocusOnTab: visible && !busy
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.clicked();
            event.accepted = true;
        }
    }
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: root.clicked()
    FocusRing {}

    implicitWidth: content.implicitWidth + 2 * Theme.spacing.lg
    implicitHeight: 32
    radius: Theme.shape.medium
    scale: layer.pressScale
    Behavior on scale {
        PressMotion {}
    }
    color: primary ? Theme.colors.onSurface : Theme.colors.surfaceContainerHighest
    border.width: primary ? 0 : 1
    border.color: Theme.hairline(0.10)
    opacity: busy ? 0.6 : 1

    Row {
        id: content
        anchors.centerIn: parent
        spacing: Theme.spacing.sm
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            icon: root.icon
            size: 16
            color: root.primary ? Theme.colors.surface : Theme.colors.onSurfaceVariant
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            font.pixelSize: Theme.font.label
            font.weight: Font.Medium
            color: root.primary ? Theme.colors.surface : Theme.colors.onSurface
        }
    }

    StateLayer {
        id: layer
        disabled: root.busy
        tint: root.primary ? Theme.colors.surface : Theme.colors.onSurface
        onClicked: root.clicked()
    }
}
