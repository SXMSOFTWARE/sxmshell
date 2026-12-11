import QtQuick
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar

// The keyboard layout (TR, US…), shown with more than one layout; a click
// switches to the next.
BarButton {
    id: root

    objectName: "keyboardLayout"
    shown: Keyboard.switchable && Config.tools.keyboardIndicator
    horizontalPadding: Theme.spacing.sm
    tooltip: Keyboard.active + "\n" + I18n.t("Click to switch")

    onClicked: Keyboard.next()

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Keyboard.code
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.label
        font.weight: Font.Medium
        color: Theme.colors.onSurface
    }
}
