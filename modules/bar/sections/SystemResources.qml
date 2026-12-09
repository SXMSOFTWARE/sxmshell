import QtQuick
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar
import "../../../core/Utils.js" as Utils

// CPU, RAM (+ swap in the tooltip) and CPU temperature.
BarButton {
    id: root

    readonly property bool hot: SystemUsage.cpuTemp >= Config.system.tempWarning

    spacing: Theme.spacing.sm + 2
    tooltip: `CPU ${Utils.percent(SystemUsage.cpu)} · ${SystemUsage.cpuCores} threads\n` + `RAM ${Utils.formatBytes(SystemUsage.memUsed)} / ${Utils.formatBytes(SystemUsage.memTotal)}\n` + `Swap ${Utils.formatBytes(SystemUsage.swapUsed)} / ${Utils.formatBytes(SystemUsage.swapTotal)}` + (SystemUsage.hasTemp ? `\nCPU ${Math.round(SystemUsage.cpuTemp)}°C` : "")

    onClicked: ShellState.toggleControlCenter("main")

    Stat {
        icon: "memory"
        value: SystemUsage.cpu
        label: Utils.percent(SystemUsage.cpu)
    }
    Stat {
        icon: "memory_alt"
        value: SystemUsage.memPercent
        label: Utils.percent(SystemUsage.memPercent)
    }
    Stat {
        visible: SystemUsage.hasTemp
        icon: "device_thermostat"
        value: SystemUsage.cpuTemp / 100
        label: Math.round(SystemUsage.cpuTemp) + "°"
        alert: root.hot
    }

    component Stat: Row {
        id: stat

        property string icon
        property real value
        property string label
        property bool alert: false

        spacing: 5
        height: 22
        anchors.verticalCenter: parent?.verticalCenter

        Item {
            width: 22
            height: 22

            CircularGauge {
                anchors.fill: parent
                value: stat.value
                fill: stat.alert ? Theme.colors.error : Theme.colors.primary
            }
            Icon {
                anchors.centerIn: parent
                icon: stat.icon
                size: 12
                filled: true
                color: Theme.colors.onSurfaceVariant
            }
        }

        StyledText {
            height: 22
            text: stat.label
            font.pixelSize: Theme.font.label
            font.weight: Font.DemiBold
            font.features: ({
                    "tnum": 1
                })
            color: stat.alert ? Theme.colors.error : Theme.colors.onSurface
        }
    }
}
