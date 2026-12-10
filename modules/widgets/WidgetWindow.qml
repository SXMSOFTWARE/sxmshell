import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.components
import qs.services
import qs.themes

// One widget on the desktop: a card at the instance's place, with the
// widget's QML inside, or a note when it may not run (yet).
WlrLayershell {
    id: root

    property var instance
    readonly property var entry: Widgets.entry(instance.widget)
    readonly property bool allowed: Widgets.mayRun(entry)

    screen: Quickshell.screens.find(s => s.name === instance.screen) ?? Quickshell.screens[0]
    namespace: "sxmshell-widget"
    layer: WlrLayer.Bottom
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors.top: true
    anchors.left: true
    margins.left: instance.x
    margins.top: instance.y
    implicitWidth: instance.width
    implicitHeight: instance.height
    visible: Widgets.scanned

    Rectangle {
        anchors.fill: parent
        radius: Theme.shape.extraLarge
        color: Theme.alpha(Theme.colors.surfaceContainer, 0.86)
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
        clip: true

        // Each instance has its own Loader: a widget that fails to load
        // only takes down its own card.
        Loader {
            id: loader
            anchors.fill: parent
            active: root.allowed
            source: Widgets.source(root.entry)
            onLoaded: item.settings = Qt.binding(() => Widgets.settingsOf(root.instance))
        }

        Column {
            anchors.centerIn: parent
            width: parent.width - 2 * Theme.spacing.lg
            visible: !root.allowed || loader.status === Loader.Error
            spacing: Theme.spacing.xs

            StyledText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.entry?.manifest?.name ?? root.instance.widget
                font.weight: Font.Medium
                color: Theme.colors.onSurface
            }
            StyledText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: !root.entry ? I18n.t("Not installed") : root.entry.errors.length ? I18n.t("Broken manifest") : loader.status === Loader.Error ? I18n.t("Failed to load") : I18n.t("Waiting for your approval in Settings → Widgets")
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
            }
        }
    }
}
