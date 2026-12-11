import QtQuick
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar

// GPU usage and temperature. Hidden when no supported GPU is found.
BarButton {
    id: root

    readonly property bool hot: Gpu.temp >= Config.system.tempWarning

    shown: Gpu.available
    // Keeps the sampler running while this section is in the bar.
    Component.onCompleted: Gpu.acquire()
    Component.onDestruction: Gpu.release()
    spacing: 5
    tooltip: `GPU (${Gpu.vendor})` + (Gpu.usage >= 0 ? `\nUsage ${Math.round(Gpu.usage * 100)}%` : "") + (Gpu.temp >= 0 ? `\nTemperature ${Math.round(Gpu.temp)}°C` : "") + (Gpu.vramTotal > 0 ? `\nVRAM ${Math.round(Gpu.vramUsed)} / ${Math.round(Gpu.vramTotal)} MiB` : "")

    onClicked: ShellState.toggleControlCenter("main")

    Item {
        width: 22
        height: 22
        anchors.verticalCenter: parent.verticalCenter

        CircularGauge {
            anchors.fill: parent
            value: Math.max(0, Gpu.usage)
            fill: Theme.colors.tertiary
        }
        Icon {
            anchors.centerIn: parent
            icon: "developer_board"
            size: 12
            color: Theme.colors.onSurfaceVariant
        }
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: (Gpu.usage >= 0 ? Math.round(Gpu.usage * 100) + "%" : "") + (Gpu.usage >= 0 && Gpu.temp >= 0 ? "  " : "") + (Gpu.temp >= 0 ? Math.round(Gpu.temp) + "°" : "")
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.label
        color: root.hot ? Theme.colors.error : Theme.colors.onSurface
    }
}
