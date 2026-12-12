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
        title: I18n.t("Language")
        note: I18n.t("Auto follows LANG. Missing translations stay in English.")

        SettingRow {
            label: I18n.t("Interface language")
            Choice {
                options: [{ id: "auto", label: I18n.t("Auto") }, { id: "en", label: "English" }, { id: "tr", label: "Türkçe" }]
                value: Config.locale.language
                onPicked: id => Config.locale.language = id
            }
        }
    }

    Section {
        title: I18n.t("Color")

        SettingRow {
            label: I18n.t("Mode")
            Choice {
                options: [{ id: "dark", label: I18n.t("Dark") }, { id: "light", label: I18n.t("Light") }]
                value: Theme.dark ? "dark" : "light"
                onPicked: id => {
                    Config.theme.autoMode = "off";
                    Config.theme.mode = id;
                }
            }
        }
        SettingRow {
            label: I18n.t("Switch by itself")
            description: Config.theme.autoMode === "sun" ? I18n.t("Dark from sunset to sunrise at the weather location (07:00-19:00 without one)") : Config.theme.autoMode === "wallpaper" ? I18n.t("Dark for a dark wallpaper, light for a bright one (needs ImageMagick)") : I18n.t("Off: the mode stays as set")
            Choice {
                options: [{ id: "off", label: I18n.t("Off") }, { id: "sun", label: I18n.t("Sun") }, { id: "wallpaper", label: I18n.t("Wallpaper") }]
                value: Config.theme.autoMode
                onPicked: id => Config.theme.autoMode = id
            }
        }
        SettingRow {
            label: I18n.t("Accent")
            description: Config.theme.preset === "custom" && Config.theme.source !== "" ? I18n.t("From %1", [Config.theme.source]) : Theme.preset.name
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
            label: I18n.t("Accent color")
            description: I18n.t("A #rrggbb value overrides the preset; empty goes back to it")
            Field {
                id: accentField
                implicitWidth: 120
                mono: true
                placeholder: I18n.t("#dc143c")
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
            label: I18n.t("Surface tint")
            description: I18n.t("0 keeps panels graphite; higher lets the accent hue in")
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
        title: I18n.t("Wallpaper")
        note: I18n.t("Super+W opens the picker. The shell draws the wallpaper itself; choose swww if you would rather it set the picture with swww, awww or hyprpaper.")

        SettingRow {
            label: I18n.t("Folder")
            ControlRow {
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
                    text: I18n.t("Open picker")
                    onClicked: {
                        ShellState.settingsOpen = false;
                        ShellState.toggleWallpaper();
                    }
                }
            }
        }
        SettingRow {
            label: I18n.t("Drawn by")
            Choice {
                options: [{ id: "shell", label: I18n.t("Shell") }, { id: "swww", label: "swww / hyprpaper" }]
                value: Config.wallpaper.backend
                onPicked: id => Config.wallpaper.backend = id
            }
        }
        SettingRow {
            label: I18n.t("Transition")
            Choice {
                options: [{ id: "grow", label: I18n.t("Grow") }, { id: "fade", label: I18n.t("Fade") }, { id: "wipe", label: I18n.t("Wipe") }, { id: "none", label: I18n.t("None") }]
                value: Config.wallpaper.transition
                onPicked: id => Config.wallpaper.transition = id
            }
        }
        SettingRow {
            label: I18n.t("Colors follow the wallpaper")
            description: I18n.t("Each new wallpaper sets the accent colors with matugen")
            Switch {
                checked: Config.wallpaper.syncColors
                onClicked: Config.wallpaper.syncColors = !Config.wallpaper.syncColors
            }
        }
        SettingRow {
            objectName: "perWorkspace"
            label: I18n.t("A picture per workspace")
            description: I18n.t("In the picker choose \"Workspace N\" to give the workspace on screen its own picture; the others keep the shared one")
            Switch {
                checked: Config.wallpaper.perWorkspace
                onClicked: Config.wallpaper.perWorkspace = !Config.wallpaper.perWorkspace
            }
        }
        Repeater {
            model: Config.wallpaper.perWorkspace ? Object.keys(Config.wallpaper.workspaces ?? {}).sort((a, b) => Number(a) - Number(b)) : []
            SettingRow {
                id: wsRow
                required property string modelData
                objectName: "workspacePicture"
                label: I18n.t("Workspace %1", [modelData])
                description: String((Config.wallpaper.workspaces ?? {})[modelData] ?? "").replace(Paths.home, "~")
                TextButton {
                    text: I18n.t("Use the shared one")
                    onClicked: Wallpaper.clearWorkspace(wsRow.modelData)
                }
            }
        }
    }

    Section {
        title: I18n.t("Live wallpaper")
        note: I18n.t("Videos play with mpvpaper; Wallpaper Engine scenes and web items with linux-wallpaperengine. Pick one in the wallpaper picker's Live tab, for every screen or just one. Video thumbnails come from ffmpegthumbnailer or ffmpeg.")

        SettingRow {
            label: I18n.t("Video folder")
            Field {
                implicitWidth: 260
                mono: true
                text: Config.wallpaper.live.videoFolder
                onCommitted: t => Config.wallpaper.live.videoFolder = t.trim()
            }
        }
        SettingRow {
            label: I18n.t("Wallpaper Engine folder")
            description: I18n.t("Steam's workshop folder for Wallpaper Engine (app 431960)")
            Field {
                implicitWidth: 260
                mono: true
                text: Config.wallpaper.live.workshopFolder
                onCommitted: t => Config.wallpaper.live.workshopFolder = t.trim()
            }
        }
        SettingRow {
            label: I18n.t("Frame rate")
            description: I18n.t("Wallpaper Engine scenes")
            NumberSlider {
                from: 10
                to: 60
                stepSize: 5
                value: Config.wallpaper.live.fps
                format: v => Math.round(v) + " fps"
                onMoved: Config.wallpaper.live.fps = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Sound")
            Switch {
                checked: !Config.wallpaper.live.mute
                onClicked: Config.wallpaper.live.mute = !Config.wallpaper.live.mute
            }
        }
        SettingRow {
            label: I18n.t("Pause under full-screen windows")
            description: I18n.t("Saves power and battery")
            Switch {
                checked: Config.wallpaper.live.pauseHidden
                onClicked: Config.wallpaper.live.pauseHidden = !Config.wallpaper.live.pauseHidden
            }
        }
        SettingRow {
            objectName: "liveBattery"
            label: I18n.t("Still picture on battery")
            description: LiveWallpaper.pausedOnBattery && LiveWallpaper.playing ? I18n.t("On battery now: the players are stopped") : I18n.t("Stops the players while unplugged and shows the item's preview; they start again on mains")
            Switch {
                checked: Config.wallpaper.live.pauseOnBattery
                onClicked: Config.wallpaper.live.pauseOnBattery = !Config.wallpaper.live.pauseOnBattery
            }
        }
        SettingRow {
            objectName: "liveGameMode"
            label: I18n.t("Still picture in game mode")
            description: I18n.t("Stops the players while game mode is on, so the graphics card is the game's")
            Switch {
                checked: Config.wallpaper.live.pauseInGameMode
                onClicked: Config.wallpaper.live.pauseInGameMode = !Config.wallpaper.live.pauseInGameMode
            }
        }
        SettingRow {
            label: I18n.t("Playing")
            description: LiveWallpaper.current.path !== undefined ? I18n.t("%1 on every screen", [LiveWallpaper.current.title]) : I18n.t("Nothing: a still picture is showing")
            TextButton {
                visible: LiveWallpaper.playing
                text: I18n.t("Stop all")
                onClicked: LiveWallpaper.stop()
            }
        }
        // Screens with their own item (picked with the screen choice in
        // the wallpaper picker's Live tab).
        Repeater {
            model: Object.keys(LiveWallpaper.screens).filter(k => LiveWallpaper.screens[k] && LiveWallpaper.screens[k].path !== undefined)
            SettingRow {
                id: screenRow
                required property string modelData
                objectName: "liveScreen"
                label: modelData
                description: (LiveWallpaper.screens[modelData] ?? {}).title ?? ""
                TextButton {
                    text: I18n.t("Use the shared one")
                    onClicked: LiveWallpaper.stop(screenRow.modelData)
                }
            }
        }
    }

    Section {
        title: I18n.t("Colors from elsewhere")
        note: ThemeImport.status

        SettingRow {
            label: I18n.t("Wallpaper")
            description: I18n.t("Material colors from the current wallpaper, with matugen")
            ControlRow {
                Field {
                    implicitWidth: 220
                    mono: true
                    placeholder: I18n.t("auto (swww / hyprpaper)")
                    text: Config.theme.wallpaper
                    onCommitted: t => Config.theme.wallpaper = t.trim()
                }
                TextButton {
                    text: I18n.t("Apply")
                    busy: ThemeImport.busy
                    onClicked: ThemeImport.fromWallpaper()
                }
            }
        }
        SettingRow {
            label: I18n.t("pywal / wallust")
            description: I18n.t("~/.cache/wal/colors.json")
            TextButton {
                text: I18n.t("Apply")
                onClicked: ThemeImport.fromPywal()
            }
        }
        SettingRow {
            label: I18n.t("base16 scheme")
            description: I18n.t("A .yaml file from tinted-theming")
            ControlRow {
                Field {
                    id: schemePath
                    implicitWidth: 220
                    mono: true
                    placeholder: I18n.t("~/schemes/gruvbox-dark.yaml")
                }
                TextButton {
                    text: I18n.t("Apply")
                    onClicked: ThemeImport.fromBase16(schemePath.value.trim())
                }
            }
        }
    }

    Section {
        title: I18n.t("Theme files")
        note: I18n.t("A theme file holds the look: colors, mode, material, shape and fonts, not your wallpaper. Saved in %1.", [ThemeImport.themesDir.replace(Paths.home, "~")])

        SettingRow {
            objectName: "themeFiles"
            label: I18n.t("Save this look")
            ControlRow {
                Field {
                    id: themeName
                    implicitWidth: 180
                    placeholder: I18n.t("Name")
                    onCommitted: t => ThemeImport.exportTheme(t)
                }
                TextButton {
                    text: I18n.t("Save")
                    onClicked: ThemeImport.exportTheme(themeName.value)
                }
            }
        }
        SettingRow {
            label: I18n.t("Open a theme file")
            description: ThemeImport.canUndo ? I18n.t("Applied; Undo goes back to the look before") : I18n.t("Bad values in it are skipped")
            ControlRow {
                Field {
                    id: themePath
                    implicitWidth: 220
                    mono: true
                    placeholder: "~/Downloads/theme.json"
                    onCommitted: t => ThemeImport.importFile(t)
                }
                TextButton {
                    text: I18n.t("Open")
                    onClicked: ThemeImport.importFile(themePath.value)
                }
                TextButton {
                    visible: ThemeImport.canUndo
                    text: I18n.t("Undo")
                    onClicked: ThemeImport.undo()
                }
            }
        }
        Repeater {
            model: ThemeImport.saved
            SettingRow {
                id: savedRow
                required property var modelData
                label: modelData.name
                description: modelData.path.replace(Paths.home, "~")
                TextButton {
                    text: I18n.t("Use")
                    onClicked: ThemeImport.importFile(savedRow.modelData.path)
                }
            }
        }
    }

    Section {
        title: I18n.t("Shape and type")

        SettingRow {
            label: I18n.t("Corner radius")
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
            objectName: "cursorRow"
            label: I18n.t("Cursor")
            description: Config.theme.cursor === "auto" ? I18n.t("Bibata: black on a dark theme, white on a light one") : ""
            ControlRow {
                Dropdown {
                    Layout.preferredWidth: 220
                    mono: false
                    options: ["auto"].concat(Cursors.themes)
                    value: Config.theme.cursor
                    label: v => v === "auto" ? I18n.t("Automatic") : v.replace(/-/g, " ")
                    onPicked: v => Config.theme.cursor = v
                }
                Choice {
                    options: Cursors.sizes.map(s => ({ id: String(s), label: String(s) }))
                    value: String(Cursors.size)
                    onPicked: id => Config.theme.cursorSize = Number(id)
                }
            }
        }
        SettingRow {
            label: I18n.t("Material")
            description: Config.theme.material === "glass" ? I18n.t("See-through panels with a thin rim and a light along the top edge; the blur comes from Hyprland") : I18n.t("Solid panels")
            Choice {
                options: [{ id: "solid", label: I18n.t("Solid") }, { id: "glass", label: I18n.t("Glass") }]
                value: Config.theme.material
                onPicked: id => Config.theme.material = id
            }
        }
        SettingRow {
            label: I18n.t("Set Hyprland's blur")
            description: I18n.t("Applies the blur with hyprctl while the shell runs (glass adds vibrancy and a little noise). Off: your Hyprland config decides.")
            Switch {
                checked: Config.theme.applyCompositorBlur
                onClicked: Config.theme.applyCompositorBlur = !Config.theme.applyCompositorBlur
            }
        }
        SettingRow {
            label: I18n.t("Window borders in theme colours")
            description: I18n.t("Hyprland's window borders and corners follow the theme. Off: your Hyprland config decides.")
            Switch {
                checked: Config.theme.hyprlandColors
                onClicked: Config.theme.hyprlandColors = !Config.theme.hyprlandColors
            }
        }
        SettingRow {
            label: I18n.t("Terminal in theme colours")
            description: I18n.t("kitty takes the theme's colours (kitty.conf includes sxmshell-theme.conf).")
            Switch {
                checked: Config.theme.terminalColors
                onClicked: Config.theme.terminalColors = !Config.theme.terminalColors
            }
        }
        SettingRow {
            label: I18n.t("Apps in theme colours")
            description: I18n.t("GTK apps such as Thunar follow dark and light mode and take the accent (gtk.css imports sxmshell-colors.css). Restart an app that was already open.")
            Switch {
                checked: Config.theme.gtkColors
                onClicked: Config.theme.gtkColors = !Config.theme.gtkColors
            }
        }
        SettingRow {
            label: I18n.t("Panel transparency")
            description: I18n.t("Blur comes from Hyprland's layerrule")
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
            label: I18n.t("Text size")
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
            label: I18n.t("Interface font")
            Field {
                text: Config.theme.fontFamily
                onCommitted: t => Config.theme.fontFamily = t.trim() || "Inter"
            }
        }
        SettingRow {
            label: I18n.t("Mono font")
            description: I18n.t("Figures, the fetch block, keycaps")
            Field {
                mono: true
                text: Config.theme.monoFamily
                onCommitted: t => Config.theme.monoFamily = t.trim() || "JetBrains Mono"
            }
        }
    }

    Section {
        objectName: "windowsSection"
        title: I18n.t("Windows")
        note: Config.theme.hyprlandColors ? I18n.t("Hyprland draws these. Windows programs (Wine, SxMcellar) stay opaque.") : I18n.t("Needs “Window borders in theme colours” on")

        SettingRow {
            label: I18n.t("Focused window")
            description: I18n.t("Opacity of the window you work in")
            NumberSlider {
                objectName: "windowOpacity"
                from: 0.5
                to: 1
                stepSize: 0.01
                value: Config.theme.windowOpacity
                format: v => Math.round(v * 100) + "%"
                onMoved: Config.theme.windowOpacity = Math.round(value * 100) / 100
            }
        }
        SettingRow {
            label: I18n.t("Other windows")
            description: I18n.t("Opacity of the windows behind it")
            NumberSlider {
                from: 0.3
                to: 1
                stepSize: 0.01
                value: Config.theme.inactiveOpacity
                format: v => Math.round(v * 100) + "%"
                onMoved: Config.theme.inactiveOpacity = Math.round(value * 100) / 100
            }
        }
        SettingRow {
            label: I18n.t("Dim other windows")
            description: I18n.t("Darkens the windows you are not using; 0 is off")
            NumberSlider {
                from: 0
                to: 0.6
                stepSize: 0.02
                value: Config.theme.dimInactive
                format: v => Math.round(v * 100) + "%"
                onMoved: Config.theme.dimInactive = Math.round(value * 100) / 100
            }
        }
        SettingRow {
            label: I18n.t("Fullscreen stays opaque")
            description: I18n.t("Videos and games in fullscreen are not see-through")
            Switch {
                checked: Config.theme.fullscreenOpaque
                onClicked: Config.theme.fullscreenOpaque = !Config.theme.fullscreenOpaque
            }
        }
        SettingRow {
            label: I18n.t("Presets")
            ControlRow {
                TextButton {
                    text: I18n.t("Opaque")
                    onClicked: {
                        Config.theme.windowOpacity = 1;
                        Config.theme.inactiveOpacity = 1;
                        Config.theme.dimInactive = 0;
                    }
                }
                TextButton {
                    text: I18n.t("Soft")
                    onClicked: {
                        Config.theme.windowOpacity = 0.96;
                        Config.theme.inactiveOpacity = 0.88;
                        Config.theme.dimInactive = 0;
                    }
                }
                TextButton {
                    text: I18n.t("Glassy")
                    onClicked: {
                        Config.theme.windowOpacity = 0.9;
                        Config.theme.inactiveOpacity = 0.78;
                        Config.theme.dimInactive = 0.1;
                    }
                }
                TextButton {
                    text: I18n.t("Focus")
                    onClicked: {
                        Config.theme.windowOpacity = 1;
                        Config.theme.inactiveOpacity = 0.92;
                        Config.theme.dimInactive = 0.3;
                    }
                }
            }
        }
    }

    Section {
        title: I18n.t("Motion and character")

        SettingRow {
            label: I18n.t("Shell motion")
            description: Config.accessibility.reduceMotion ? I18n.t("Off while Reduce motion is on (Accessibility)") : (Theme.saving && Config.theme.motion !== "off" ? I18n.t("Calm while on battery (System → Performance and memory)") : I18n.t("How panels and popups come and go"))
            Choice {
                objectName: "motionProfile"
                options: [{ id: "off", label: I18n.t("Off") }, { id: "calm", label: I18n.t("Calm") }, { id: "standard", label: I18n.t("Standard") }, { id: "lively", label: I18n.t("Lively") }]
                value: Config.theme.motion
                onPicked: id => Config.theme.motion = id
            }
        }
        SettingRow {
            label: I18n.t("Animation speed")
            description: I18n.t("0 turns animations off")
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
            label: I18n.t("Popup style")
            description: I18n.t("How panels, menus and popups come in")
            Choice {
                objectName: "popupStyle"
                options: [{ id: "auto", label: I18n.t("Automatic") }, { id: "slide", label: I18n.t("Slide") }, { id: "zoom", label: I18n.t("Grow") }, { id: "fade", label: I18n.t("Fade") }]
                value: Config.theme.popupStyle
                onPicked: id => Config.theme.popupStyle = id
            }
        }
        SettingRow {
            label: I18n.t("Window animations")
            description: Config.theme.hyprlandColors ? I18n.t("How Hyprland opens, closes and moves windows and workspaces") : I18n.t("Needs “Window borders in theme colours” on")
            Dropdown {
                objectName: "windowAnimations"
                Layout.preferredWidth: 220
                mono: false
                readonly property var names: ({ smooth: I18n.t("Smooth"), snappy: I18n.t("Snappy"), bouncy: I18n.t("Bouncy"), slide: I18n.t("Slide"), fade: I18n.t("Fade"), zoom: I18n.t("Grow"), off: I18n.t("Off") })
                options: ["smooth", "snappy", "bouncy", "slide", "fade", "zoom", "off"]
                value: Config.theme.windowAnimations
                label: v => names[v] ?? v
                onPicked: v => Config.theme.windowAnimations = v
            }
        }
        SettingRow {
            visible: Config.theme.windowAnimations !== "off"
            label: I18n.t("Workspace change")
            description: I18n.t("How the next workspace comes in")
            Dropdown {
                Layout.preferredWidth: 220
                mono: false
                readonly property var names: ({ auto: I18n.t("As the animation"), slide: I18n.t("Slide"), vertical: I18n.t("Slide up and down"), fade: I18n.t("Fade"), slidefade: I18n.t("Slide and fade") })
                options: ["auto", "slide", "vertical", "fade", "slidefade"]
                value: Config.theme.workspaceAnimation
                label: v => names[v] ?? v
                onPicked: v => Config.theme.workspaceAnimation = v
            }
        }
        SettingRow {
            visible: Config.theme.windowAnimations !== "off"
            label: I18n.t("Window animation speed")
            NumberSlider {
                from: 0.25
                to: 3
                stepSize: 0.05
                value: Config.theme.windowAnimationSpeed
                format: v => v.toFixed(2).replace(/0$/, "") + "x"
                onMoved: Config.theme.windowAnimationSpeed = value
            }
        }
        SettingRow {
            label: I18n.t("Shadows")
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
            label: I18n.t("SxM identity")
            description: I18n.t("Full: cat icons, drips and the ink launcher")
            Choice {
                options: [{ id: "off", label: I18n.t("Off") }, { id: "subtle", label: I18n.t("Subtle") }, { id: "full", label: I18n.t("Full") }]
                value: Config.identity.intensity
                onPicked: id => Config.identity.intensity = id
            }
        }
    }
}
