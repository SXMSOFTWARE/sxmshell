import QtQuick
import qs.core
import qs.components
import qs.services
import qs.themes

// A widget in its card: the instance's style (card, glass, bare), the
// widget's QML in its own Loader, or a note when it may not run (yet).
// Used on the desktop (WidgetWindow) and on the lock screen.
Rectangle {
    id: root

    property var instance
    property bool allowed: false
    // On the lock screen: the widget is told (property locked), and a card
    // that may not run is left out instead of asking for approval.
    property bool locked: false
    readonly property var entry: Widgets.entry(instance.widget)
    readonly property var chrome: Widgets.chromeOf(instance)
    readonly property bool loaded: loader.status === Loader.Ready
    readonly property var item: loader.item
    // The glass style's top-edge light.
    readonly property real highlight: root.chrome.highlight

    objectName: "widgetCard"
    radius: Theme.shape.extraLarge
    color: Theme.alpha(Theme.colors.surfaceContainer, root.chrome.fill)
    border.width: root.chrome.border > 0 ? 1 : 0
    border.color: Theme.alpha(Theme.colors.onSurface, root.chrome.border)
    clip: true
    visible: !locked || allowed

    Rectangle {
        visible: root.highlight > 0
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 1
        height: parent.radius
        radius: parent.radius
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Theme.alpha(Theme.colors.onSurface, root.highlight)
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
            if (item.instanceId !== undefined)
                item.instanceId = root.instance.id;
            if (item.locked !== undefined)
                item.locked = Qt.binding(() => root.locked);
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
