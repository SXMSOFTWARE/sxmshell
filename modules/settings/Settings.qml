pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.components.icons
import qs.integrations
import qs.services
import qs.themes

// SxMsettings: one window for everything in config.json.
// Changes apply immediately; Config writes them to disk.
OverlayWindow {
    id: root

    readonly property var pages: [
        { id: "account", label: I18n.t("Account"), icon: "account_circle" },
        { id: "appearance", label: I18n.t("Appearance"), icon: "palette" },
        { id: "layout", label: I18n.t("Layout"), icon: "dashboard" },
        { id: "displays", label: I18n.t("Displays"), icon: "monitor" },
        { id: "disks", label: I18n.t("Disks"), icon: "hard_drive" },
        { id: "dock", label: I18n.t("Dock and launcher"), icon: "space_dashboard" },
        { id: "widgets", label: I18n.t("Widgets"), icon: "widgets" },
        { id: "mascot", label: I18n.t("Mascot"), icon: "pets" },
        { id: "notifications", label: I18n.t("Notifications"), icon: "notifications" },
        { id: "clock", label: I18n.t("Clock and weather"), icon: "calendar_month" },
        { id: "system", label: I18n.t("System"), icon: "memory" },
        { id: "keys", label: I18n.t("Shortcuts"), icon: "keyboard" },
        { id: "about", label: I18n.t("About"), icon: "info" }
    ]
    readonly property alias pageLoader: page
    readonly property alias pageFlick: flick
    readonly property var current: pages.find(p => p.id === ShellState.settingsPage) ?? pages[0]
    readonly property string pageFile: {
        const id = current.id;
        return Qt.resolvedUrl("pages/" + id.charAt(0).toUpperCase() + id.slice(1) + "Page.qml");
    }

    screen: pinnedScreen
    namespace: "sxmshell-settings"
    open: ShellState.settingsOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.3
    onDismissed: ShellState.settingsOpen = false

    onOpenChanged: if (open)
        panel.forceActiveFocus()

    Elevation {
        target: panel
    }

    Rectangle {
        id: panel

        anchors.centerIn: parent
        width: Math.min(920, parent.width - 64)
        height: Math.min(640, parent.height - 96)
        radius: Theme.shape.extraLarge
        color: Theme.colors.surface
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
        clip: true
        focus: true
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.98

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }

        Keys.onEscapePressed: ShellState.settingsOpen = false
        Keys.onPressed: event => {
            if (!(event.modifiers & Qt.ControlModifier))
                return;
            const i = root.pages.indexOf(root.current);
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_PageDown) {
                ShellState.settingsPage = root.pages[(i + 1) % root.pages.length].id;
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_PageUp) {
                ShellState.settingsPage = root.pages[(i + root.pages.length - 1) % root.pages.length].id;
                event.accepted = true;
            }
        }

        // Swallow clicks so they don't reach the dismiss area behind.
        MouseArea {
            anchors.fill: parent
        }

        RowLayout {
            anchors.fill: parent
            // Inside the border, so the sidebar doesn't paint over it.
            anchors.margins: panel.border.width
            spacing: 0

            // Sidebar. clip doesn't round corners, so the sidebar rounds its
            // own left side to match the panel; the patch squares the right.
            Rectangle {
                id: sidebar

                Layout.fillHeight: true
                Layout.preferredWidth: 220
                radius: panel.radius - panel.border.width
                color: Theme.colors.surfaceContainerLow

                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: sidebar.radius
                    color: sidebar.color
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacing.md
                    spacing: 2

                    RowLayout {
                        Layout.leftMargin: Theme.spacing.sm
                        Layout.bottomMargin: Theme.spacing.md
                        Layout.topMargin: Theme.spacing.xs
                        spacing: Theme.spacing.sm

                        IdentityIcon {
                            cat: "settings"
                            material: "tune"
                            filled: false
                            size: 20
                            color: Theme.colors.onSurface
                        }
                        StyledText {
                            text: I18n.t("Settings")
                            font.pixelSize: Theme.font.title
                            font.weight: Font.Medium
                        }
                    }

                    Repeater {
                        model: root.pages

                        Rectangle {
                            id: nav

                            required property var modelData
                            readonly property bool active: root.current.id === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: Theme.shape.medium
                            color: active ? Theme.colors.surfaceContainerHigh : "transparent"

                            StateLayer {
                                radius: nav.radius
                                onClicked: ShellState.settingsPage = nav.modelData.id
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spacing.sm
                                anchors.rightMargin: Theme.spacing.sm
                                spacing: Theme.spacing.sm

                                Icon {
                                    icon: nav.modelData.icon
                                    size: 18
                                    color: nav.active ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: nav.modelData.label
                                    color: nav.active ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                                }
                            }

                            Rectangle {
                                visible: nav.active
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: 14
                                radius: 1
                                color: Theme.colors.accent
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    RowLayout {
                        Layout.leftMargin: Theme.spacing.sm
                        spacing: Theme.spacing.xs
                        Keycap {
                            keys: ["Esc"]
                        }
                        Text {
                            text: I18n.t("close")
                            color: Theme.colors.outline
                            font.family: Theme.font.mono
                            font.pixelSize: 11
                        }
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: Theme.alpha(Theme.colors.onSurface, 0.06)
                }
            }

            // Content
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: Theme.spacing.xl
                    Layout.bottomMargin: Theme.spacing.md

                    StyledText {
                        Layout.fillWidth: true
                        text: root.current.label
                        font.pixelSize: Theme.font.headline
                        font.weight: Font.Medium
                    }
                    IconButton {
                        icon: "close"
                        onClicked: ShellState.settingsOpen = false
                    }
                }

                Flickable {
                    id: flick

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentHeight: page.implicitHeight + Theme.spacing.xl * 2
                    boundsBehavior: Flickable.StopAtBounds

                    Loader {
                        id: page

                        x: Theme.spacing.xl
                        width: flick.width - Theme.spacing.xl * 2
                        active: root.shown
                        source: root.pageFile
                        onSourceChanged: flick.contentY = 0
                    }
                }
            }
        }
    }
}
