pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Keybinds.js" as KB

// Super+/ (or Super+F1): every key binding, grouped and searchable, with
// the launcher's own keys at the end. Typing filters; Esc clears, then
// closes. Built when first opened.
OverlayWindow {
    id: root

    property string query: ""
    readonly property var sections: KB.guide(Shortcuts.list, query, s => I18n.t(s))

    screen: pinnedScreen
    namespace: "sxmshell-shortcuts"
    want: ShellState.shortcutsOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.55
    onDismissed: ShellState.shortcutsOpen = false

    onOpenChanged: {
        query = "";
        search.text = "";
        if (open)
            search.focusInput();
    }

    Rectangle {
        id: panel
        objectName: "shortcutPanel"

        anchors.centerIn: parent
        width: Math.min(parent.width - 96, 880)
        height: Math.min(parent.height - 120, 640)
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        border.width: 1
        border.color: Theme.hairline(0.08)
        GlassRim {
            radius: parent.radius
        }

        PopupMotion {
            id: motion
            shown: root.open
            from: "center"
            closedScale: 0.97
        }
        opacity: motion.opacity
        scale: motion.scale
        transform: Translate {
            x: motion.x
            y: motion.y
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.md

                StyledText {
                    text: I18n.t("Keyboard shortcuts")
                    font.pixelSize: Theme.font.headline
                    font.weight: Font.Medium
                }
                SearchBox {
                    id: search
                    objectName: "shortcutSearch"
                    Layout.fillWidth: true
                    placeholder: I18n.t("Search shortcuts")
                    onTextChanged: root.query = text
                    onKeyPressed: event => {
                        if (event.key !== Qt.Key_Escape)
                            return;
                        if (text !== "")
                            text = "";
                        else
                            ShellState.shortcutsOpen = false;
                        event.accepted = true;
                    }
                }
                IconButton {
                    icon: "settings"
                    tooltip: I18n.t("Change keys")
                    onClicked: ShellState.openSettings("keys")
                }
            }

            Flickable {
                id: flick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentHeight: flow.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Flow {
                    id: flow
                    width: flick.width
                    spacing: Theme.spacing.lg

                    Repeater {
                        model: root.sections

                        ColumnLayout {
                            id: group
                            required property var modelData
                            width: (flow.width - Theme.spacing.lg) / 2
                            spacing: 2

                            StyledText {
                                Layout.bottomMargin: Theme.spacing.xs
                                text: group.modelData.title
                                font.weight: Font.Medium
                                color: Theme.colors.primary
                            }
                            Repeater {
                                model: group.modelData.items

                                RowLayout {
                                    id: line
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 26
                                    spacing: Theme.spacing.sm

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: line.modelData.label
                                        elide: Text.ElideRight
                                        color: Theme.colors.onSurfaceVariant
                                    }
                                    Keycap {
                                        keys: line.modelData.caps
                                    }
                                }
                            }
                        }
                    }
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                visible: root.sections.length === 0
                text: I18n.t("No shortcut matches")
                color: Theme.colors.outline
            }
        }
    }
}
