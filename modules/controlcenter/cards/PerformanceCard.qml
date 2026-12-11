import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.themes
import "../../../core/Utils.js" as Utils
import qs.core
import qs.modules.settings.parts

// System readout in mono: name, value, a hairline meter. Neutral unless a
// value crosses its warning line.
ColumnLayout {
    id: card
    spacing: Theme.spacing.sm

    // GPU figures are sampled only while the control center is open.
    property bool holdingGpu: false
    readonly property bool wantGpu: ShellState.controlCenterOpen
    function holdGpu(on) {
        if (on === holdingGpu)
            return;
        holdingGpu = on;
        if (on)
            Gpu.acquire();
        else
            Gpu.release();
    }
    property Hold hold: Hold {
        target: SystemUsage
        active: card.wantGpu
    }
    onWantGpuChanged: holdGpu(wantGpu)
    Component.onCompleted: holdGpu(wantGpu)
    Component.onDestruction: holdGpu(false)

    Metric {
        label: I18n.t("cpu")
        value: SystemUsage.cpu
        text: Utils.percent(SystemUsage.cpu) + (SystemUsage.hasTemp ? "  " + Math.round(SystemUsage.cpuTemp) + "°C" : "")
        alert: SystemUsage.cpuTemp >= Config.system.tempWarning
    }
    Metric {
        label: I18n.t("mem")
        value: SystemUsage.memPercent
        text: Utils.formatBytes(SystemUsage.memUsed) + " / " + Utils.formatBytes(SystemUsage.memTotal)
    }
    Metric {
        visible: SystemUsage.swapTotal > 0
        label: I18n.t("swap")
        value: SystemUsage.swapPercent
        text: Utils.formatBytes(SystemUsage.swapUsed) + " / " + Utils.formatBytes(SystemUsage.swapTotal)
    }
    Metric {
        visible: Gpu.available
        label: I18n.t("gpu")
        value: Math.max(0, Gpu.usage)
        text: (Gpu.usage >= 0 ? Math.round(Gpu.usage * 100) + "%" : "") + (Gpu.temp >= 0 ? "  " + Math.round(Gpu.temp) + "°C" : "")
        alert: Gpu.temp >= Config.system.tempWarning
    }
    Metric {
        visible: Power.hasBattery
        label: I18n.t("bat")
        value: Power.percentage
        text: Utils.percent(Power.percentage) + (Power.charging ? "  charging" : Power.timeToEmpty > 0 ? "  " + Utils.formatDuration(Power.timeToEmpty) + " left" : "")
        alert: Power.percentage < 0.15 && !Power.charging
    }

    TextButton {
        objectName: "openProcesses"
        Layout.alignment: Qt.AlignRight
        icon: "list"
        text: I18n.t("Processes")
        onClicked: ShellState.controlCenterPage = "processes"
    }

    component Metric: RowLayout {
        id: metric

        property string label
        property real value
        property string text
        property bool alert: false

        Layout.fillWidth: true
        spacing: Theme.spacing.md

        Text {
            Layout.preferredWidth: 40
            text: metric.label
            color: Theme.colors.outline
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.label
        }
        MiniBar {
            Layout.fillWidth: true
            value: metric.value
            fill: metric.alert ? Theme.colors.error : Theme.colors.onSurfaceVariant
        }
        Text {
            Layout.preferredWidth: 136
            horizontalAlignment: Text.AlignRight
            text: metric.text
            color: metric.alert ? Theme.colors.error : Theme.colors.onSurfaceVariant
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.label
        }
    }
}
