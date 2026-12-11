pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.core
import qs.services
import qs.themes

// cpu / mem / swap in the fetch style: mono labels, thin bars, figures.
Item {
    id: root

    property var settings: ({ showSwap: true })
    property Hold hold: Hold {
        target: SystemUsage
    }

    implicitWidth: 280
    implicitHeight: 136

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Theme.spacing.lg
        spacing: Theme.spacing.md

        Repeater {
            model: [
                { label: "cpu", value: SystemUsage.cpu, text: Math.round(SystemUsage.cpu * 100) + "%" + (SystemUsage.hasTemp ? "  " + Math.round(SystemUsage.cpuTemp) + "°" : "") },
                { label: "mem", value: SystemUsage.memPercent, text: (SystemUsage.memUsed / 1048576).toFixed(1) + " GiB" },
                { label: "swap", value: SystemUsage.swapPercent, text: Math.round(SystemUsage.swapPercent * 100) + "%", hidden: !root.settings.showSwap || SystemUsage.swapTotal <= 0 }
            ].filter(r => !r.hidden)

            Row {
                id: row
                required property var modelData
                spacing: Theme.spacing.md
                width: parent.width

                StyledText {
                    width: 40
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.label
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.onSurfaceVariant
                }
                MiniBar {
                    anchors.verticalCenter: parent.verticalCenter
                    width: row.width - 40 - figure.width - 2 * Theme.spacing.md
                    height: 4
                    value: row.modelData.value
                    fill: row.modelData.value > 0.85 ? Theme.colors.accent : Theme.colors.onSurface
                }
                StyledText {
                    id: figure
                    width: 84
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    text: row.modelData.text
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.onSurface
                }
            }
        }
    }
}
