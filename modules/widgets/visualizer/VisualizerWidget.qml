pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../../core/Cava.js" as C

// Audio levels from cava. Looks: bars (from the bottom), mirror (from the
// middle, both ways), dots (one dot per bar at its level).
Item {
    id: root

    property var settings: ({ look: "bars", bars: 32, accent: false })
    readonly property int count: Math.max(8, Math.min(48, Number(settings.bars) || 32))
    readonly property var levels: C.resample(Cava.levels, count)
    readonly property color tint: settings.accent ? Theme.colors.accent : Theme.colors.onSurface

    implicitWidth: 400
    implicitHeight: 136

    Component.onCompleted: Cava.acquire()
    Component.onDestruction: Cava.release()

    Row {
        id: band

        anchors.fill: parent
        anchors.margins: Theme.spacing.lg
        spacing: Math.max(2, Math.round(width / root.count * 0.3))
        visible: Cava.available
        readonly property real barWidth: (width - spacing * (root.count - 1)) / root.count

        Repeater {
            model: root.count

            Item {
                id: slot

                required property int index
                readonly property real level: root.levels[index] ?? 0

                width: band.barWidth
                height: band.height

                Rectangle {
                    visible: root.settings.look !== "dots"
                    width: parent.width
                    radius: Math.min(width / 2, 3)
                    height: Math.max(width, slot.level * parent.height)
                    anchors.bottom: root.settings.look === "mirror" ? undefined : parent.bottom
                    anchors.verticalCenter: root.settings.look === "mirror" ? parent.verticalCenter : undefined
                    color: root.tint
                    opacity: 0.35 + 0.65 * slot.level
                    Behavior on height {
                        enabled: Theme.anim.enabled
                        NumberAnimation {
                            duration: 60
                        }
                    }
                }
                Rectangle {
                    visible: root.settings.look === "dots"
                    width: parent.width
                    height: width
                    radius: width / 2
                    y: (parent.height - height) * (1 - slot.level)
                    color: root.tint
                    opacity: 0.35 + 0.65 * slot.level
                }
            }
        }
    }

    StyledText {
        anchors.centerIn: parent
        visible: !Cava.available
        text: I18n.t("Needs cava")
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.small
        color: Theme.colors.onSurfaceVariant
    }
}
