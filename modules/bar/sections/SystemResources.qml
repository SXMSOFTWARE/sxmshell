import QtQuick
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar
import "../../../core/Utils.js" as Utils

// cpu / mem / temp as a mono readout. Turns red only past tempWarning.
BarButton {
    id: root

    property Hold hold: Hold {
        target: SystemUsage
    }
    readonly property bool hot: SystemUsage.cpuTemp >= Config.system.tempWarning

    spacing: Theme.spacing.md
    tooltip: `CPU ${Utils.percent(SystemUsage.cpu)} · ${SystemUsage.cpuCores} threads\n` + `RAM ${Utils.formatBytes(SystemUsage.memUsed)} / ${Utils.formatBytes(SystemUsage.memTotal)}\n` + `Swap ${Utils.formatBytes(SystemUsage.swapUsed)} / ${Utils.formatBytes(SystemUsage.swapTotal)}` + (SystemUsage.hasTemp ? `\nCPU ${Math.round(SystemUsage.cpuTemp)}°C` : "")

    onClicked: ShellState.toggleControlCenter("main")

    Stat {
        key: "cpu"
        value: Utils.percent(SystemUsage.cpu)
    }
    Stat {
        key: "mem"
        value: Utils.percent(SystemUsage.memPercent)
    }
    Stat {
        visible: SystemUsage.hasTemp
        key: "tmp"
        value: Math.round(SystemUsage.cpuTemp) + "°"
        alert: root.hot
    }

    component Stat: Row {
        id: stat

        property string key
        property string value
        property bool alert: false

        spacing: 6
        anchors.verticalCenter: parent?.verticalCenter

        Text {
            text: stat.key
            color: Theme.colors.outline
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.label
        }
        Text {
            // Fixed width so the bar does not shift as numbers change.
            width: metrics.width
            text: stat.value
            color: stat.alert ? Theme.colors.error : Theme.colors.onSurface
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.label
        }
        TextMetrics {
            id: metrics
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.label
            text: I18n.t("100%")
        }
    }
}
