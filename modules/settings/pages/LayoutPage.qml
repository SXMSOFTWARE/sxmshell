pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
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
            columns: 4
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
                    border.color: Theme.alpha(Theme.colors.onSurface, selected ? 0.18 : 0.06)

                    // The screen
                    Rectangle {
                        id: thumb
                        x: Theme.spacing.md
                        y: Theme.spacing.md
                        width: parent.width - 2 * Theme.spacing.md
                        height: width * 0.6
                        radius: Theme.shape.small
                        color: "#0e0f12"
                        border.width: 1
                        border.color: Theme.alpha("#ffffff", 0.06)
                        clip: true

                        readonly property color ink: Theme.alpha("#ffffff", 0.22)
                        readonly property real u: width / 100

                        // strip: one bar across the top
                        Rectangle {
                            visible: card.style === "strip"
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
                            width: 34 * thumb.u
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
                            border.color: Theme.alpha("#ffffff", 0.12)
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

    Section {
        title: "Bar"

        SettingRow {
            label: "Show the bar"
            Switch {
                checked: Config.bar.enabled
                onClicked: Config.bar.enabled = !Config.bar.enabled
            }
        }
        SettingRow {
            label: "Position"
            description: "Cat Island only appears with the bar at the top"
            Choice {
                options: [{ id: "top", label: "Top" }, { id: "bottom", label: "Bottom" }]
                value: Config.bar.position
                onPicked: id => Config.bar.position = id
            }
        }
        SettingRow {
            label: "Floating groups"
            description: "Detached islands with a gap to the edge (not in strip layouts)"
            Switch {
                checked: Config.bar.floating
                onClicked: Config.bar.floating = !Config.bar.floating
            }
        }
        SettingRow {
            label: "Height"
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
            label: "Grey tray icons"
            description: "Draw app icons in the tray without their colors"
            Switch {
                checked: Config.bar.trayMonochrome
                onClicked: Config.bar.trayMonochrome = !Config.bar.trayMonochrome
            }
        }
        SettingRow {
            label: "Clock format"
            description: "Qt format, e.g. HH:mm or h:mm AP"
            Field {
                implicitWidth: 120
                mono: true
                text: Config.bar.timeFormat
                onCommitted: t => Config.bar.timeFormat = t.trim() || "HH:mm"
            }
        }
    }

    Section {
        title: "Workspaces"

        SettingRow {
            label: "Count"
            NumberSlider {
                from: 1
                to: 10
                stepSize: 1
                value: Config.workspaces.count
                onMoved: Config.workspaces.count = Math.round(value)
            }
        }
        SettingRow {
            label: "Numbers"
            description: "Off shows small dots"
            Switch {
                checked: Config.workspaces.showNumbers
                onClicked: Config.workspaces.showNumbers = !Config.workspaces.showNumbers
            }
        }
        SettingRow {
            label: "Show empty workspaces"
            Switch {
                checked: Config.workspaces.showEmpty
                onClicked: Config.workspaces.showEmpty = !Config.workspaces.showEmpty
            }
        }
        SettingRow {
            label: "Per monitor"
            Switch {
                checked: Config.workspaces.perMonitor
                onClicked: Config.workspaces.perMonitor = !Config.workspaces.perMonitor
            }
        }
    }
}
