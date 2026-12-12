import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.core
import qs.services
import qs.themes
import qs.modules.settings.parts

// Accessibility: the screen magnifier, text size, contrast and motion.
ColumnLayout {
    spacing: Theme.spacing.xl

    Section {
        title: I18n.t("Magnifier")
        note: I18n.t("Hyprland zooms in around the pointer. Super + = zooms in, Super + - zooms out (Settings → Shortcuts).")

        SettingRow {
            label: I18n.t("Zoom")
            description: HyprExtras.zoom > 1 ? I18n.t("%1×", [HyprExtras.zoom]) : I18n.t("Off")
            NumberSlider {
                objectName: "zoomSlider"
                from: 1
                to: 5
                stepSize: 0.25
                value: Config.accessibility.zoom
                format: v => v <= 1 ? I18n.t("off") : v.toFixed(2).replace(/\.?0+$/, "") + "×"
                onMoved: Config.accessibility.zoom = value
            }
        }
        SettingRow {
            label: I18n.t("Step")
            description: I18n.t("How much each key press zooms")
            NumberSlider {
                from: 0.25
                to: 1
                stepSize: 0.25
                value: Config.accessibility.zoomStep
                format: v => "+" + v.toFixed(2).replace(/\.?0+$/, "")
                onMoved: Config.accessibility.zoomStep = value
            }
        }
        SectionActions {
            visible: HyprExtras.zoom > 1
            TextButton {
                text: I18n.t("Zoom out completely")
                icon: "zoom_out"
                onClicked: HyprExtras.zoomReset()
            }
        }
    }

    Section {
        title: I18n.t("Seeing")

        SettingRow {
            label: I18n.t("Text size")
            description: I18n.t("The shell's text; apps keep their own")
            NumberSlider {
                objectName: "textSize"
                from: 0.8
                to: 1.6
                stepSize: 0.05
                value: Config.theme.fontScale
                format: v => Math.round(v * 100) + "%"
                onMoved: Config.theme.fontScale = Math.round(value * 100) / 100
            }
        }
        SettingRow {
            label: I18n.t("High contrast")
            description: I18n.t("Stronger text and outlines, panels you can't see through")
            Switch {
                objectName: "highContrast"
                checked: Config.accessibility.highContrast
                onClicked: Config.accessibility.highContrast = !Config.accessibility.highContrast
            }
        }
    }

    Section {
        title: I18n.t("Motion")

        SettingRow {
            label: I18n.t("Reduce motion")
            description: I18n.t("No animations in the shell or for windows")
            Switch {
                objectName: "reduceMotion"
                checked: Config.accessibility.reduceMotion
                onClicked: Config.accessibility.reduceMotion = !Config.accessibility.reduceMotion
            }
        }
    }
}
