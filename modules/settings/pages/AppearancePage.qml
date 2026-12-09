pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts

ColumnLayout {
    spacing: Theme.spacing.xl

    Section {
        title: "Color"

        SettingRow {
            label: "Mode"
            Choice {
                options: [{ id: "dark", label: "Dark" }, { id: "light", label: "Light" }]
                value: Theme.dark ? "dark" : "light"
                onPicked: id => Config.theme.mode = id
            }
        }
        SettingRow {
            label: "Accent"
            description: Config.theme.preset === "custom" && Config.theme.source !== "" ? "From " + Config.theme.source : Theme.preset.name
            Row {
                spacing: Theme.spacing.sm
                Repeater {
                    model: Theme.presets.filter(p => p.id !== "custom")
                    Rectangle {
                        id: sw
                        required property var modelData
                        readonly property bool selected: Config.theme.preset === modelData.id
                        width: 24
                        height: 24
                        radius: 12
                        color: "transparent"
                        border.width: selected ? 2 : 0
                        border.color: Theme.colors.onSurface
                        Rectangle {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            radius: 8
                            color: sw.modelData.accent
                        }
                        MouseArea {
                            id: swArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ThemeImport.reset(sw.modelData.id)
                        }
                        Tooltip {
                            target: swArea
                            text: sw.modelData.name
                        }
                    }
                }
            }
        }
        SettingRow {
            label: "Accent color"
            description: "A #rrggbb value overrides the preset; empty goes back to it"
            Field {
                id: accentField
                implicitWidth: 120
                mono: true
                placeholder: "#dc143c"
                text: Config.theme.colors.accent
                // Empty clears the override; anything that is not #rrggbb is
                // ignored and the field shows the current value again.
                onCommitted: t => {
                    const v = t.trim();
                    if (v === "" || /^#[0-9a-fA-F]{6}$/.test(v))
                        Config.theme.colors.accent = v;
                    else
                        accentField.reset();
                }
            }
        }
        SettingRow {
            label: "Surface tint"
            description: "0 keeps panels graphite; higher lets the accent hue in"
            NumberSlider {
                from: 0
                to: 1
                stepSize: 0.02
                value: Config.theme.surfaceTint
                format: v => Math.round(v * 100) + "%"
                onMoved: Config.theme.surfaceTint = value
            }
        }
    }

    Section {
        title: "Wallpaper"
        note: "Super+W opens the picker. It sets the wallpaper with swww, or with hyprpaper when that is what runs."

        SettingRow {
            label: "Folder"
            Row {
                spacing: Theme.spacing.sm
                Field {
                    implicitWidth: 220
                    mono: true
                    text: Config.wallpaper.folder
                    onCommitted: t => {
                        if (t.trim() !== "")
                            Config.wallpaper.folder = t.trim();
                    }
                }
                TextButton {
                    text: "Open picker"
                    onClicked: {
                        ShellState.settingsOpen = false;
                        ShellState.toggleWallpaper();
                    }
                }
            }
        }
        SettingRow {
            label: "Transition"
            Choice {
                options: [{ id: "grow", label: "Grow" }, { id: "fade", label: "Fade" }, { id: "wipe", label: "Wipe" }, { id: "none", label: "None" }]
                value: Config.wallpaper.transition
                onPicked: id => Config.wallpaper.transition = id
            }
        }
        SettingRow {
            label: "Colors follow the wallpaper"
            description: "Each new wallpaper sets the accent colors with matugen"
            Switch {
                checked: Config.wallpaper.syncColors
                onClicked: Config.wallpaper.syncColors = !Config.wallpaper.syncColors
            }
        }
    }

    Section {
        title: "Colors from elsewhere"
        note: ThemeImport.status

        SettingRow {
            label: "Wallpaper"
            description: "Material colors from the current wallpaper, with matugen"
            Row {
                spacing: Theme.spacing.sm
                Field {
                    implicitWidth: 220
                    mono: true
                    placeholder: "auto (swww / hyprpaper)"
                    text: Config.theme.wallpaper
                    onCommitted: t => Config.theme.wallpaper = t.trim()
                }
                TextButton {
                    text: "Apply"
                    busy: ThemeImport.busy
                    onClicked: ThemeImport.fromWallpaper()
                }
            }
        }
        SettingRow {
            label: "pywal / wallust"
            description: "~/.cache/wal/colors.json"
            TextButton {
                text: "Apply"
                onClicked: ThemeImport.fromPywal()
            }
        }
        SettingRow {
            label: "base16 scheme"
            description: "A .yaml file from tinted-theming"
            Row {
                spacing: Theme.spacing.sm
                Field {
                    id: schemePath
                    implicitWidth: 220
                    mono: true
                    placeholder: "~/schemes/gruvbox-dark.yaml"
                }
                TextButton {
                    text: "Apply"
                    onClicked: ThemeImport.fromBase16(schemePath.value.trim())
                }
            }
        }
    }

    Section {
        title: "Shape and type"

        SettingRow {
            label: "Corner radius"
            NumberSlider {
                from: 0
                to: 20
                stepSize: 1
                value: Config.theme.radius
                format: v => Math.round(v) + "px"
                onMoved: Config.theme.radius = value
            }
        }
        SettingRow {
            label: "Panel transparency"
            description: "Blur comes from Hyprland's layerrule"
            NumberSlider {
                from: 0
                to: 0.6
                stepSize: 0.02
                value: Config.theme.transparency
                format: v => Math.round(v * 100) + "%"
                onMoved: Config.theme.transparency = value
            }
        }
        SettingRow {
            label: "Text size"
            NumberSlider {
                from: 0.8
                to: 1.4
                stepSize: 0.05
                value: Config.theme.fontScale
                format: v => Math.round(v * 100) + "%"
                onMoved: Config.theme.fontScale = value
            }
        }
        SettingRow {
            label: "Interface font"
            Field {
                text: Config.theme.fontFamily
                onCommitted: t => Config.theme.fontFamily = t.trim() || "Inter"
            }
        }
        SettingRow {
            label: "Mono font"
            description: "Figures, the fetch block, keycaps"
            Field {
                mono: true
                text: Config.theme.monoFamily
                onCommitted: t => Config.theme.monoFamily = t.trim() || "JetBrains Mono"
            }
        }
    }

    Section {
        title: "Motion and character"

        SettingRow {
            label: "Animation speed"
            description: "0 turns animations off"
            NumberSlider {
                from: 0
                to: 2
                stepSize: 0.1
                value: Config.theme.animationSpeed
                format: v => v <= 0 ? "off" : v.toFixed(1) + "x"
                onMoved: Config.theme.animationSpeed = value
            }
        }
        SettingRow {
            label: "Shadows"
            NumberSlider {
                from: 0
                to: 1
                stepSize: 0.05
                value: Config.theme.shadow
                format: v => Math.round(v * 100) + "%"
                onMoved: Config.theme.shadow = value
            }
        }
        SettingRow {
            label: "SxM identity"
            description: "Full: cat icons, drips and the ink launcher"
            Choice {
                options: [{ id: "off", label: "Off" }, { id: "subtle", label: "Subtle" }, { id: "full", label: "Full" }]
                value: Config.identity.intensity
                onPicked: id => Config.identity.intensity = id
            }
        }
    }
}
