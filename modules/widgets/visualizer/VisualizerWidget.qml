import QtQuick
import qs.components
import qs.core
import qs.services
import qs.themes

// Audio levels from cava. Looks: bars (from the bottom), mirror (from the
// middle, both ways), dots (one dot per bar at its level).
Item {
    id: root

    property var settings: ({ look: "bars", bars: 32, accent: false })
    readonly property int count: Math.max(8, Math.min(48, Number(settings.bars) || 32))
    readonly property color tint: settings.accent ? Theme.colors.accent : Theme.colors.onSurface

    implicitWidth: 400
    implicitHeight: 136

    Component.onCompleted: Cava.acquire()
    Component.onDestruction: Cava.release()

    Spectrum {
        anchors.fill: parent
        anchors.margins: Theme.spacing.lg
        visible: Cava.available
        levels: Cava.levels
        count: root.count
        look: root.settings.look ?? "bars"
        tint: root.tint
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
