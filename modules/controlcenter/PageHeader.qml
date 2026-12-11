import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.themes

// Header for detail pages: back button, title and an optional switch.
RowLayout {
    id: root

    property string title
    property bool showSwitch: false
    property bool checked: false
    signal toggled

    spacing: Theme.spacing.sm

    IconButton {
        icon: "arrow_back"
        size: Theme.size.control
        baseColor: Theme.colors.surfaceContainerHigh
        onClicked: ShellState.controlCenterPage = "main"
    }

    StyledText {
        Layout.fillWidth: true
        text: root.title
        font.pixelSize: Theme.font.headline
        font.weight: Font.Medium
    }

    Switch {
        visible: root.showSwitch
        checked: root.checked
        onClicked: root.toggled()
    }
}
