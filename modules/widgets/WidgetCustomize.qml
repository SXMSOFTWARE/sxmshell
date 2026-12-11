pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.core
import qs.services
import qs.themes
import qs.modules.settings.parts

// Customize… from a widget's right-click menu: the same form as Settings →
// Widgets, in a panel beside the widget. Changes show on the widget as
// they are made; Esc, Done or a click outside closes it.
OverlayWindow {
    id: root

    readonly property var instance: Widgets.instances.find(i => i.id === Widgets.customizing) ?? null
    readonly property var entry: instance ? Widgets.entry(instance.widget) : null
    // Stays filled while the close animation runs.
    property var shownInstance: null
    onInstanceChanged: if (instance)
        shownInstance = instance

    screen: instance ? (Quickshell.screens.find(s => s.name === instance.screen) ?? pinnedScreen) : pinnedScreen
    namespace: "sxmshell-widget-customize"
    open: instance !== null
    exclusiveKeyboard: true
    onDismissed: Widgets.customizing = ""

    // Beside the widget: right of it when there is room, else left, else
    // over it; vertically level with it, inside the screen.
    readonly property real panelW: 400
    readonly property real panelH: Math.min(height - 48, form.implicitHeight + header.height + footer.height + 3 * Theme.spacing.lg)
    readonly property real panelX: {
        const i = shownInstance;
        if (!i)
            return 0;
        if (i.x + i.width + 16 + panelW <= width - 16)
            return i.x + i.width + 16;
        if (i.x - 16 - panelW >= 16)
            return i.x - 16 - panelW;
        return Math.max(16, Math.min(width - panelW - 16, i.x));
    }
    readonly property real panelY: shownInstance ? Math.max(16, Math.min(height - panelH - 16, shownInstance.y)) : 0

    Elevation {
        target: card
    }

    Rectangle {
        id: card
        objectName: "widgetCustomize"

        x: root.panelX
        y: root.panelY
        width: root.panelW
        height: root.panelH
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
        clip: true

        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.96
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.emphasizedDecel
            }
        }

        Keys.onEscapePressed: Widgets.customizing = ""
        focus: root.open

        Item {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.spacing.lg
            height: 32

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: close.left
                elide: Text.ElideRight
                text: root.entry?.manifest?.name ?? root.shownInstance?.widget ?? ""
                font.pixelSize: Theme.font.title
                font.weight: Font.Medium
                color: Theme.colors.onSurface
            }
            IconButton {
                id: close
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "close"
                onClicked: Widgets.customizing = ""
            }
        }

        Flickable {
            anchors.top: header.bottom
            anchors.bottom: footer.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.spacing.lg
            contentHeight: form.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            WidgetForm {
                id: form
                width: parent.width
                instance: root.shownInstance ?? ({ id: "", widget: "", settings: {} })
            }
        }

        Row {
            id: footer
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.sm
            height: 36

            TextButton {
                text: I18n.t("Move and resize")
                onClicked: {
                    Widgets.customizing = "";
                    Widgets.arrange(false);
                }
            }
            TextButton {
                primary: true
                text: I18n.t("Done")
                onClicked: Widgets.customizing = ""
            }
        }
    }
}
