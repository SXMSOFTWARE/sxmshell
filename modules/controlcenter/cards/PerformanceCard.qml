import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.themes
import "../../../core/Utils.js" as Utils

// System performance overview (+ battery details on laptops).
Card {
    implicitHeight: grid.implicitHeight + Theme.spacing.md * 2
    level: 0

    GridLayout {
        id: grid
        anchors.fill: parent
        anchors.margins: Theme.spacing.md
        columns: 3
        columnSpacing: Theme.spacing.md
        rowSpacing: Theme.spacing.sm

        Metric {
            icon: "memory"
            label: "CPU"
            value: SystemUsage.cpu
            text: Utils.percent(SystemUsage.cpu) + (SystemUsage.hasTemp ? "  " + Math.round(SystemUsage.cpuTemp) + "°C" : "")
            alert: SystemUsage.cpuTemp >= Config.system.tempWarning
        }
        Metric {
            icon: "memory_alt"
            label: "RAM"
            value: SystemUsage.memPercent
            text: Utils.formatBytes(SystemUsage.memUsed) + " / " + Utils.formatBytes(SystemUsage.memTotal)
        }
        Metric {
            visible: SystemUsage.swapTotal > 0
            icon: "swap_horiz"
            label: "Swap"
            value: SystemUsage.swapPercent
            text: Utils.formatBytes(SystemUsage.swapUsed) + " / " + Utils.formatBytes(SystemUsage.swapTotal)
        }
        Metric {
            visible: Gpu.available
            icon: "developer_board"
            label: "GPU"
            value: Math.max(0, Gpu.usage)
            text: (Gpu.usage >= 0 ? Math.round(Gpu.usage * 100) + "%" : "") + (Gpu.temp >= 0 ? "  " + Math.round(Gpu.temp) + "°C" : "")
            fill: Theme.colors.tertiary
            alert: Gpu.temp >= Config.system.tempWarning
        }
        Metric {
            visible: Power.hasBattery
            icon: Power.icon
            label: "Battery"
            value: Power.percentage
            text: Utils.percent(Power.percentage) + (Power.charging ? " · charging" : Power.timeToEmpty > 0 ? " · " + Utils.formatDuration(Power.timeToEmpty) : "")
            fill: Power.percentage < 0.15 ? Theme.colors.error : Theme.colors.success
        }
    }

    component Metric: Item {
        id: metric

        property string icon
        property string label
        property real value
        property string text
        property bool alert: false
        property color fill: alert ? Theme.colors.error : Theme.colors.primary

        Layout.columnSpan: 3
        Layout.fillWidth: true
        implicitHeight: 34

        Icon {
            id: metricIcon
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            icon: metric.icon
            size: 18
            color: Theme.colors.onSurfaceVariant
        }
        StyledText {
            id: metricLabel
            anchors.left: metricIcon.right
            anchors.leftMargin: Theme.spacing.sm
            anchors.top: parent.top
            text: metric.label
            font.pixelSize: Theme.font.label
            font.weight: Font.DemiBold
        }
        StyledText {
            anchors.right: parent.right
            anchors.top: parent.top
            text: metric.text
            font.pixelSize: Theme.font.small
            color: metric.alert ? Theme.colors.error : Theme.colors.onSurfaceVariant
        }
        MiniBar {
            anchors.left: metricLabel.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            value: metric.value
            fill: metric.fill
        }
    }
}
