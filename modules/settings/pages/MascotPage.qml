pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.components.mascot
import qs.services
import qs.themes
import qs.modules.settings.parts
import qs.core

ColumnLayout {
    spacing: Theme.spacing.xl

    // The cat, large, in its current mood.
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 160
        radius: Theme.shape.large
        color: Theme.colors.surfaceContainer
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.06)

        Mascot {
            id: big
            anchors.left: parent.left
            anchors.leftMargin: Theme.spacing.xl
            anchors.verticalCenter: parent.verticalCenter
            size: 112
            mood: CatMoments.mood
        }
        ColumnLayout {
            anchors.left: big.right
            anchors.leftMargin: Theme.spacing.xl
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacing.xl
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacing.xs
            StyledText {
                text: I18n.t("The SxM cat")
                font.pixelSize: Theme.font.title
                font.weight: Font.Medium
            }
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                elide: Text.ElideNone
                text: I18n.t("Opens the launcher from the dock, peeks in when a notification arrives, sleeps when Silent is on and looks tired when the battery runs low.")
                color: Theme.colors.onSurfaceVariant
            }
            Text {
                text: "mood: " + CatMoments.mood
                color: Theme.colors.outline
                font.family: Theme.font.mono
                font.pixelSize: 12
            }
        }
    }

    Section {
        title: I18n.t("Where it lives")

        SettingRow {
            label: I18n.t("Show the cat")
            Switch {
                checked: Config.mascot.enabled
                onClicked: Config.mascot.enabled = !Config.mascot.enabled
            }
        }
        SettingRow {
            label: I18n.t("Placement")
            description: I18n.t("The launcher button it replaces")
            Choice {
                options: [{ id: "dock", label: I18n.t("Dock") }, { id: "bar", label: I18n.t("Bar") }]
                value: Config.mascot.placement
                onPicked: id => Config.mascot.placement = id
            }
        }
    }

    Section {
        title: I18n.t("What it does")

        Repeater {
            model: [
                { key: "blink", label: I18n.t("Blinks"), description: I18n.t("Every 8 to 20 seconds") },
                { key: "hover", label: I18n.t("Looks up when hovered"), description: "" },
                { key: "notify", label: I18n.t("Peeks in on notifications"), description: I18n.t("With the count; click it to open the control center") },
                { key: "sleep", label: I18n.t("Sleeps in Silent mode"), description: "" },
                { key: "tired", label: I18n.t("Tired on low battery"), description: "" },
                { key: "loading", label: I18n.t("Drips while an app starts"), description: "" },
                { key: "inkLauncher", label: I18n.t("Ink launcher"), description: I18n.t("With identity set to Full") }
            ]
            SettingRow {
                id: momentRow
                required property var modelData
                label: modelData.label
                description: modelData.description
                Switch {
                    checked: Config.mascot.moments[momentRow.modelData.key]
                    onClicked: Config.mascot.moments[momentRow.modelData.key] = !checked
                }
            }
        }
    }
}
