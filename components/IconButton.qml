import QtQuick
import qs.themes
import qs.components.icons

// Icon button on the control radius. `toggled` = raised surface + accent icon.
Rectangle {
    id: root

    property string icon: ""
    // Optional SxM cat icon used instead of `icon` (unless identity is off).
    property string cat: ""
    property real size: Theme.size.control
    property real iconSize: size * 0.55
    property bool toggled: false
    property bool filledIcon: false
    property color baseColor: "transparent"
    property color iconColor: toggled ? Theme.colors.accent : Theme.colors.onSurfaceVariant
    property alias hovered: layer.containsMouse
    property string tooltip: ""

    signal clicked(var mouse)

    // Keyboard: Tab reaches it, Space or Enter presses it.
    activeFocusOnTab: visible && enabled
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.clicked({ button: Qt.LeftButton, x: width / 2, y: height / 2 });
            event.accepted = true;
        }
    }
    Accessible.role: Accessible.Button
    Accessible.name: tooltip !== "" ? tooltip : icon
    Accessible.checked: toggled
    Accessible.onPressAction: root.clicked({ button: Qt.LeftButton, x: width / 2, y: height / 2 })
    FocusRing {}

    implicitWidth: size
    implicitHeight: size
    radius: Math.min(Theme.shape.medium, Math.min(width, height) / 2)
    scale: layer.pressScale
    Behavior on scale {
        PressMotion {}
    }
    color: toggled ? Theme.colors.surfaceContainerHighest : baseColor

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.medium
        }
    }

    IdentityIcon {
        anchors.centerIn: parent
        cat: root.cat
        material: root.icon
        size: root.iconSize
        filled: root.filledIcon
        color: root.iconColor
    }

    StateLayer {
        id: layer
        tint: root.toggled ? Theme.colors.onPrimary : Theme.colors.onSurface
        onClicked: mouse => root.clicked(mouse)
    }

    Tooltip {
        target: layer
        text: root.tooltip
    }
}
