pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts

ColumnLayout {
    spacing: Theme.spacing.xl

    // Layout picker: a small drawing of each screen.
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: Theme.spacing.md
            rowSpacing: Theme.spacing.md

            Repeater {
                model: LayoutManager.builtIn

                Rectangle {
                    id: card

                    required property string modelData
                    readonly property var def: LayoutManager.defs[modelData] ?? ({})
                    readonly property bool selected: LayoutManager.id === modelData
                    readonly property string style: def.shells?.topbar?.style ?? "islands"

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: thumb.height + info.implicitHeight + 3 * Theme.spacing.md
                    radius: Theme.shape.large
                    color: selected ? Theme.colors.surfaceContainerHigh : Theme.colors.surfaceContainer
                    border.width: 1
                    border.color: Theme.hairline(selected ? 0.18 : 0.06)

                    // The screen
                    Rectangle {
                        id: thumb
                        x: Theme.spacing.md
                        y: Theme.spacing.md
                        width: parent.width - 2 * Theme.spacing.md
                        height: width * 0.6
                        radius: Theme.shape.small
                        color: Theme.colors.surfaceContainerLowest
                        border.width: 1
                        border.color: Theme.hairline(0.06)
                        clip: true

                        readonly property color ink: Theme.alpha(Theme.colors.onSurface, 0.22)
                        readonly property real u: width / 100

                        // frame: a border with a rounded opening
                        Rectangle {
                            visible: card.def.shells?.frame?.enabled ?? false
                            x: -10 * thumb.u
                            y: -10 * thumb.u
                            width: parent.width + 20 * thumb.u
                            height: parent.height + 20 * thumb.u
                            color: "transparent"
                            border.width: 11.5 * thumb.u
                            border.color: thumb.ink
                            radius: 15 * thumb.u
                        }
                        // strip: one bar across the top
                        Rectangle {
                            visible: card.style === "strip" && (card.def.shells?.topbar?.enabled ?? true)
                            width: parent.width
                            height: 4 * thumb.u
                            color: thumb.ink
                        }
                        // islands: three floating groups
                        Repeater {
                            model: card.style === "islands" ? [[2, 22], [40, 20], [70, 28]] : []
                            Rectangle {
                                required property var modelData
                                x: modelData[0] * thumb.u
                                y: 2 * thumb.u
                                width: modelData[1] * thumb.u
                                height: 4 * thumb.u
                                radius: height / 2
                                color: thumb.ink
                            }
                        }
                        // split: two side strips and the island with ears
                        Repeater {
                            model: card.style === "split" ? [[2, 24], [66, 32]] : []
                            Rectangle {
                                required property var modelData
                                x: modelData[0] * thumb.u
                                y: 2 * thumb.u
                                width: modelData[1] * thumb.u
                                height: 4 * thumb.u
                                radius: height / 2
                                color: thumb.ink
                            }
                        }
                        Item {
                            visible: card.def.shells?.island?.enabled ?? false
                            x: 38 * thumb.u
                            y: 1 * thumb.u
                            width: 24 * thumb.u
                            height: 7 * thumb.u
                            Rectangle {
                                anchors.fill: parent
                                anchors.topMargin: 1.5 * thumb.u
                                radius: height / 2
                                color: Theme.colors.onSurface
                            }
                            Repeater {
                                model: [5, 17]
                                Rectangle {
                                    required property real modelData
                                    x: modelData * thumb.u
                                    y: 0.4 * thumb.u
                                    width: 2.4 * thumb.u
                                    height: width
                                    rotation: 45
                                    color: Theme.colors.onSurface
                                }
                            }
                        }
                        // dock
                        Rectangle {
                            visible: card.def.shells?.dock?.enabled ?? false
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3 * thumb.u
                            width: ((card.def.shells?.dock?.trailing ?? []).length > 0 ? 56 : 34) * thumb.u
                            height: 6 * thumb.u
                            radius: 2 * thumb.u
                            color: thumb.ink
                            Rectangle {
                                visible: card.def.shells?.dock?.mascot ?? false
                                x: 1.5 * thumb.u
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3.4 * thumb.u
                                height: width
                                radius: width / 2
                                color: Theme.colors.accent
                            }
                        }
                        // a window
                        Rectangle {
                            x: 12 * thumb.u
                            y: 14 * thumb.u
                            width: 52 * thumb.u
                            height: 34 * thumb.u
                            radius: 1.5 * thumb.u
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.hairline(0.12)
                        }
                    }

                    ColumnLayout {
                        id: info
                        anchors.left: thumb.left
                        anchors.right: thumb.right
                        anchors.top: thumb.bottom
                        anchors.topMargin: Theme.spacing.md
                        spacing: 2
                        RowLayout {
                            Layout.fillWidth: true
                            StyledText {
                                Layout.fillWidth: true
                                text: card.def.name ?? card.modelData
                                font.weight: Font.Medium
                            }
                            Rectangle {
                                visible: card.selected
                                width: 6
                                height: 6
                                radius: 3
                                color: Theme.colors.accent
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: card.def.summary ?? card.def.description ?? ""
                            wrapMode: Text.Wrap
                            elide: Text.ElideNone
                            maximumLineCount: 3
                            font.pixelSize: Theme.font.small
                            color: Theme.colors.onSurfaceVariant
                        }
                    }

                    StateLayer {
                        onClicked: Config.layout.id = card.modelData
                    }
                }
            }
        }
    }

    // Only with more than one screen: each can have its own layout.
    Section {
        visible: Quickshell.screens.length > 1
        title: I18n.t("Per screen")
        note: I18n.t("A screen set to Same uses the layout picked above. Popups (control center, calendar) follow the main layout.")

        Repeater {
            model: Quickshell.screens

            SettingRow {
                id: screenRow
                required property ShellScreen modelData
                label: modelData.name
                Dropdown {
                    mono: false
                    options: [""].concat(LayoutManager.builtIn)
                    value: Config.layout.screens?.[screenRow.modelData.name] ?? ""
                    label: v => v === "" ? I18n.t("Same (%1)", [LayoutManager.defs[LayoutManager.id]?.name ?? LayoutManager.id]) : (LayoutManager.defs[v]?.name ?? v)
                    onPicked: v => {
                        const m = Object.assign({}, Config.layout.screens);
                        if (v === "")
                            delete m[screenRow.modelData.name];
                        else
                            m[screenRow.modelData.name] = v;
                        Config.layout.screens = m;
                    }
                }
            }
        }
    }

    Section {
        title: I18n.t("Bar")

        SettingRow {
            label: I18n.t("Show the bar")
            Switch {
                checked: Config.bar.enabled
                onClicked: Config.bar.enabled = !Config.bar.enabled
            }
        }
        SettingRow {
            label: I18n.t("Position")
            description: I18n.t("Cat Island only appears with the bar at the top")
            Choice {
                options: [{ id: "top", label: I18n.t("Top") }, { id: "bottom", label: I18n.t("Bottom") }]
                value: Config.bar.position
                onPicked: id => Config.bar.position = id
            }
        }
        SettingRow {
            label: I18n.t("Floating groups")
            description: I18n.t("Detached islands with a gap to the edge (not in strip layouts)")
            Switch {
                checked: Config.bar.floating
                onClicked: Config.bar.floating = !Config.bar.floating
            }
        }
        SettingRow {
            label: I18n.t("Height")
            NumberSlider {
                from: 28
                to: 48
                stepSize: 2
                value: Config.bar.height
                format: v => Math.round(v) + "px"
                onMoved: Config.bar.height = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Gray tray icons")
            description: I18n.t("Draw app icons in the tray without their colors")
            Switch {
                checked: Config.bar.trayMonochrome
                onClicked: Config.bar.trayMonochrome = !Config.bar.trayMonochrome
            }
        }
    }

    Section {
        title: I18n.t("Audio visualizer")
        note: Cava.missing ? I18n.t("Needs cava; install it to see audio levels") : I18n.t("Levels come from cava, which runs only while a visualizer shows")

        SettingRow {
            objectName: "visualizerMode"
            label: I18n.t("In the bar")
            description: I18n.t("Next to the media section, or first on the right, unless the layout places it")
            Choice {
                options: [{ id: "off", label: I18n.t("Off") }, { id: "playing", label: I18n.t("While playing") }, { id: "always", label: I18n.t("Always") }]
                value: Config.bar.visualizer
                onPicked: id => Config.bar.visualizer = id
            }
        }
        SettingRow {
            visible: Config.bar.visualizer !== "off"
            label: I18n.t("Look")
            Choice {
                options: [{ id: "bars", label: I18n.t("bars") }, { id: "mirror", label: I18n.t("mirror") }, { id: "dots", label: I18n.t("dots") }]
                value: Config.bar.visualizerLook
                onPicked: id => Config.bar.visualizerLook = id
            }
        }
        SettingRow {
            visible: Config.bar.visualizer !== "off"
            label: I18n.t("Bars")
            NumberSlider {
                from: 6
                to: 24
                stepSize: 1
                value: Config.bar.visualizerBars
                onMoved: Config.bar.visualizerBars = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("In Cat Island")
            description: I18n.t("Next to the track while something plays")
            Switch {
                checked: Config.bar.islandVisualizer
                onClicked: Config.bar.islandVisualizer = !Config.bar.islandVisualizer
            }
        }
        SettingRow {
            objectName: "visualizerColors"
            label: I18n.t("Colours")
            description: I18n.t("For every visualizer: the bar, Cat Island and widgets")
            Choice {
                options: [{ id: "theme", label: I18n.t("Theme") }, { id: "accent", label: I18n.t("Accent") }, { id: "gradient", label: I18n.t("Gradient") }, { id: "rainbow", label: I18n.t("Rainbow") }]
                value: Config.visualizer.colors
                onPicked: id => Config.visualizer.colors = id
            }
        }
        SettingRow {
            label: I18n.t("Peaks")
            description: I18n.t("A small cap above each bar that waits, then falls")
            Switch {
                checked: Config.visualizer.peaks
                onClicked: Config.visualizer.peaks = !Config.visualizer.peaks
            }
        }
        SettingRow {
            label: I18n.t("Smoothing")
            description: I18n.t("Fast follows every beat; silky glides")
            Choice {
                options: [{ id: "fast", label: I18n.t("Fast") }, { id: "smooth", label: I18n.t("Smooth") }, { id: "silky", label: I18n.t("Silky") }]
                value: Config.visualizer.smoothing
                onPicked: id => Config.visualizer.smoothing = id
            }
        }
    }

    Section {
        title: I18n.t("Workspaces")

        SettingRow {
            label: I18n.t("Count")
            NumberSlider {
                from: 1
                to: 10
                stepSize: 1
                value: Config.workspaces.count
                onMoved: Config.workspaces.count = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Numbers")
            description: I18n.t("Off shows small dots")
            Switch {
                checked: Config.workspaces.showNumbers
                onClicked: Config.workspaces.showNumbers = !Config.workspaces.showNumbers
            }
        }
        SettingRow {
            label: I18n.t("Show empty workspaces")
            Switch {
                checked: Config.workspaces.showEmpty
                onClicked: Config.workspaces.showEmpty = !Config.workspaces.showEmpty
            }
        }
        SettingRow {
            label: I18n.t("Per monitor")
            Switch {
                checked: Config.workspaces.perMonitor
                onClicked: Config.workspaces.perMonitor = !Config.workspaces.perMonitor
            }
        }
    }
}
