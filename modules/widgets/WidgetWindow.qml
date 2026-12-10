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

    readonly property var chrome: Widgets.chromeOf(instance)

    Rectangle {
        id: card

        // The glass style's top-edge light.
        readonly property real highlight: root.chrome.highlight

        objectName: "widgetCard"
        anchors.fill: parent
        radius: Theme.shape.extraLarge
        color: Theme.alpha(Theme.colors.surfaceContainer, root.chrome.fill)
        border.width: root.chrome.border > 0 ? 1 : 0
        border.color: Theme.alpha(Theme.colors.onSurface, root.chrome.border)
        clip: true

        Rectangle {
            visible: card.highlight > 0
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: parent.radius
            radius: parent.radius
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Theme.alpha(Theme.colors.onSurface, card.highlight)
                }
                GradientStop {
                    position: 1
                    color: Theme.alpha(Theme.colors.onSurface, 0)
                }
            }
        }

        // Each instance has its own Loader: a widget that fails to load
        // only takes down its own card.
        Loader {
            id: loader
            anchors.fill: parent
            active: root.allowed
            source: Widgets.source(root.entry)
            onLoaded: {
                item.settings = Qt.binding(() => Widgets.settingsOf(root.instance));
                if ("instanceId" in item)
                    item.instanceId = root.instance.id;
            }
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
