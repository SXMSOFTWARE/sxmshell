pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.core
import qs.integrations
import qs.services
import qs.themes
import qs.modules.settings.parts

// Welcome: five short steps the first time the shell starts (language,
// look, layout, wallpaper, keys). Everything changes at once and stays;
// "Skip" keeps the defaults. Again from Settings -> About.
OverlayWindow {
    id: root

    property int step: 0
    readonly property var steps: ["language", "look", "layout", "wallpaper", "keys"]

    screen: pinnedScreen
    namespace: "sxmshell-welcome"
    want: ShellState.welcomeOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.55
    // Only the buttons close it.
    onDismissed: {}

    onOpenChanged: if (open) {
        step = 0;
        card.forceActiveFocus();
    }

    function finish() {
        Config.firstRun.done = true;
        ShellState.welcomeOpen = false;
    }
    function next() {
        if (step < steps.length - 1)
            step++;
        else
            finish();
    }

    // The first start: a moment after the shell is up.
    Timer {
        running: Config.ready && !Config.firstRun.done && !ShellState.welcomeOpen
        interval: 1500
        onTriggered: if (!Config.firstRun.done && !ShellState.locked)
            ShellState.welcomeOpen = true
    }

    Elevation {
        target: card
    }

    Rectangle {
        id: card
        objectName: "welcomeCard"

        anchors.centerIn: parent
        width: Math.min(560, parent.width - 64)
        height: Math.min(500, parent.height - 96)
        radius: Theme.shape.extraLarge
        color: Theme.colors.surface
        border.width: 1
        border.color: Theme.hairline(0.08)
        focus: true
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.98
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }

        Keys.onReturnPressed: root.next()
        Keys.onEscapePressed: root.finish()
        Keys.onLeftPressed: root.step = Math.max(0, root.step - 1)
        Keys.onRightPressed: root.next()

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.xl
            spacing: Theme.spacing.lg

            // Where we are: one dot per step.
            Row {
                spacing: Theme.spacing.xs
                Repeater {
                    model: root.steps.length
                    Rectangle {
                        required property int index
                        width: index === root.step ? 18 : 6
                        height: 6
                        radius: 3
                        color: index <= root.step ? Theme.colors.accent : Theme.colors.surfaceContainerHighest
                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.anim.fast
                            }
                        }
                    }
                }
            }

            StyledText {
                objectName: "welcomeTitle"
                Layout.fillWidth: true
                text: [I18n.t("Welcome to SxMshell"), I18n.t("How it looks"), I18n.t("Layout"), I18n.t("Wallpaper"), I18n.t("Keys to know")][root.step]
                font.pixelSize: Theme.font.headline
                font.weight: Font.Medium
            }
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Theme.colors.onSurfaceVariant
                text: [I18n.t("A few choices and you are set. Everything here can be changed later in Settings (Super + ,)."), I18n.t("Dark or light, and the accent colour of buttons, borders and highlights."), I18n.t("Where the bar, the dock and the panels sit."), I18n.t("Pick one now or later with Super + W. Videos and Wallpaper Engine items play as live wallpapers."), I18n.t("The ones used most. All of them, and your own: Settings → Shortcuts.")][root.step]
            }

            // The step itself.
            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: root.step

                // Language
                ColumnLayout {
                    spacing: Theme.spacing.md
                    Choice {
                        objectName: "welcomeLanguage"
                        options: [{ id: "auto", label: I18n.t("System") }, { id: "en", label: "English" }, { id: "tr", label: "Türkçe" }]
                        value: Config.locale.language
                        onPicked: id => Config.locale.language = id
                    }
                    // Without the icon font every icon draws as a word.
                    Rectangle {
                        objectName: "welcomeFonts"
                        visible: !Fonts.ok
                        Layout.fillWidth: true
                        implicitHeight: fontNote.implicitHeight + Theme.spacing.md * 2
                        radius: Theme.shape.medium
                        color: Theme.alpha(Theme.colors.warning, 0.14)
                        border.width: 1
                        border.color: Theme.alpha(Theme.colors.warning, 0.4)
                        StyledText {
                            id: fontNote
                            anchors.fill: parent
                            anchors.margins: Theme.spacing.md
                            wrapMode: Text.Wrap
                            text: I18n.t("Missing fonts: %1. Icons may show as words until they are installed (%2), then run fc-cache -f.", [Fonts.missing.join(", "), Fonts.packages || "?"])
                        }
                    }
                    Item {
                        Layout.fillHeight: true
                    }
                }

                // Look
                ColumnLayout {
                    spacing: Theme.spacing.md
                    Choice {
                        options: [{ id: "dark", label: I18n.t("Dark") }, { id: "light", label: I18n.t("Light") }]
                        value: Config.theme.mode
                        onPicked: id => Config.theme.mode = id
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm
                        Repeater {
                            model: Theme.presets.filter(p => p.id !== "custom")
                            Rectangle {
                                id: swatch
                                required property var modelData
                                readonly property bool selected: Config.theme.preset === modelData.id
                                width: 36
                                height: 36
                                radius: 18
                                color: "transparent"
                                border.width: selected ? 2 : 1
                                border.color: selected ? Theme.colors.onSurface : Theme.hairline(0.1)
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 26
                                    height: 26
                                    radius: 13
                                    color: swatch.modelData.accent
                                }
                                StateLayer {
                                    radius: 18
                                    onClicked: Config.theme.preset = swatch.modelData.id
                                }
                            }
                        }
                    }
                    Item {
                        Layout.fillHeight: true
                    }
                }

                // Layout
                ColumnLayout {
                    spacing: Theme.spacing.xs
                    Repeater {
                        model: LayoutManager.builtIn
                        Rectangle {
                            id: lay
                            required property string modelData
                            readonly property var def: LayoutManager.defs[modelData] ?? ({})
                            readonly property bool selected: LayoutManager.id === modelData
                            Layout.fillWidth: true
                            implicitHeight: 40
                            radius: Theme.shape.medium
                            color: selected ? Theme.colors.surfaceContainerHigh : "transparent"
                            StateLayer {
                                radius: lay.radius
                                onClicked: Config.layout.id = lay.modelData
                            }
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spacing.md
                                anchors.rightMargin: Theme.spacing.md
                                StyledText {
                                    text: I18n.t(lay.def.name ?? lay.modelData)
                                    font.weight: Font.Medium
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: I18n.t(lay.def.summary ?? "")
                                    color: Theme.colors.onSurfaceVariant
                                    elide: Text.ElideRight
                                }
                                Icon {
                                    visible: lay.selected
                                    icon: "check"
                                    size: 18
                                }
                            }
                        }
                    }
                }

                // Wallpaper
                ColumnLayout {
                    spacing: Theme.spacing.md
                    RowLayout {
                        spacing: Theme.spacing.sm
                        TextButton {
                            text: I18n.t("Choose a wallpaper")
                            icon: "wallpaper"
                            primary: true
                            onClicked: {
                                root.finish();
                                ShellState.toggleWallpaper();
                            }
                        }
                        TextButton {
                            text: I18n.t("Default")
                            onClicked: Wallpaper.set(Wallpaper.defaultPath)
                        }
                    }
                    Item {
                        Layout.fillHeight: true
                    }
                }

                // Keys
                GridLayout {
                    columns: 2
                    rowSpacing: Theme.spacing.sm
                    columnSpacing: Theme.spacing.lg
                    Repeater {
                        model: [
                            { keys: ["Super", "Space"], label: "Launcher" },
                            { keys: ["Alt", "Tab"], label: "Switch windows" },
                            { keys: ["Super", "A"], label: "Control center" },
                            { keys: ["Super", "Tab"], label: "Workspace overview" },
                            { keys: ["Super", "Shift", "S"], label: "Screenshot" },
                            { keys: ["Super", "W"], label: "Wallpaper" },
                            { keys: ["Super", ","], label: "Settings" }
                        ]
                        RowLayout {
                            id: keyRow
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Theme.spacing.sm
                            Keycap {
                                keys: keyRow.modelData.keys
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: I18n.t(keyRow.modelData.label)
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                TextButton {
                    objectName: "welcomeSkip"
                    text: I18n.t("Skip")
                    onClicked: root.finish()
                }
                Item {
                    Layout.fillWidth: true
                }
                TextButton {
                    visible: root.step > 0
                    text: I18n.t("Back")
                    onClicked: root.step--
                }
                TextButton {
                    objectName: "welcomeNext"
                    text: root.step < root.steps.length - 1 ? I18n.t("Next") : I18n.t("Done")
                    primary: true
                    onClicked: root.next()
                }
            }
        }
    }
}
