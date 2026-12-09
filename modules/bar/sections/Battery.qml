import QtQuick
import qs.core
import qs.components
import qs.components.icons
import qs.services
import qs.themes
import qs.modules.bar
import "../../../core/Utils.js" as Utils

// Hidden on machines without a battery.
BarButton {
    id: root

    readonly property bool low: Power.percentage < 0.15 && !Power.charging

    shown: Power.hasBattery
    horizontalPadding: Theme.spacing.sm
    spacing: 3
    tooltip: `Battery ${Utils.percent(Power.percentage)}` + (Power.charging && Power.timeToFull > 0 ? `\n${Utils.formatDuration(Power.timeToFull)} until full` : "") + (!Power.charging && Power.timeToEmpty > 0 ? `\n${Utils.formatDuration(Power.timeToEmpty)} remaining` : "") + `\nProfile: ${Power.profileName}`

    onClicked: ShellState.toggleControlCenter("main")

    IdentityIcon {
        anchors.verticalCenter: parent.verticalCenter
        cat: root.low ? "battery-low" : ""
        material: Power.icon
        rotation: useCat ? 0 : 90
        size: 19
        filled: true
        color: root.low ? Theme.colors.error : Power.charging ? Theme.colors.success : Theme.colors.onSurface
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(Power.percentage * 100)
        font.pixelSize: Theme.font.label
        font.weight: Font.DemiBold
        color: Theme.colors.onSurfaceVariant
    }
}
