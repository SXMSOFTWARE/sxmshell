pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.core
import qs.services
import qs.themes

// The picker's Live tab: videos and Wallpaper Engine items. Each card shows
// the item's preview (or its kind), its title and what plays it; an item
// that cannot play here is dimmed with the reason.
GridView {
    id: root

    property int columns: 4
    property real ratio: 0.5625
    readonly property bool empty: count === 0 && LiveWallpaper.scanned

    signal picked(int index)

    cellWidth: Math.floor(width / columns)
    cellHeight: Math.floor(cellWidth * ratio)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: LiveWallpaper.items

    delegate: Item {
        id: cell

        required property var modelData
        required property int index
        readonly property bool current: LiveWallpaper.current.path === modelData.path
        readonly property bool focused: root.activeFocus && GridView.isCurrentItem
        readonly property bool missing: LiveWallpaper.missing(modelData)
        width: root.cellWidth
        height: root.cellHeight

        Rectangle {
            id: frame
            anchors.fill: parent
            anchors.margins: 4
            radius: Theme.shape.medium
            color: Theme.colors.surfaceContainerHigh
            border.width: cell.current || cell.focused ? 2 : 1
            border.color: cell.current ? Theme.colors.onSurface : cell.focused ? Theme.alpha(Theme.colors.onSurface, 0.5) : Theme.alpha(Theme.colors.onSurface, 0.08)
            clip: true
            opacity: cell.modelData.supported ? 1 : 0.5

            Image {
                id: thumb
                anchors.fill: parent
                anchors.margins: 1
                visible: status === Image.Ready
                source: cell.modelData.preview ? "file://" + cell.modelData.preview : ""
                sourceSize.width: 320
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }

            Icon {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -8
                visible: !thumb.visible
                icon: cell.modelData.kind === "video" ? "movie" : "wallpaper"
                size: 28
                color: Theme.colors.outline
            }

            // Title and kind along the bottom, on a shade so they read over
            // any preview.
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: label.implicitHeight + Theme.spacing.sm * 2
                color: Theme.alpha(Theme.colors.surface, 0.78)

                Column {
                    id: label
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Theme.spacing.sm
                    anchors.rightMargin: Theme.spacing.sm

                    StyledText {
                        width: parent.width
                        text: cell.modelData.title
                        font.pixelSize: Theme.font.small
                        elide: Text.ElideRight
                    }
                    StyledText {
                        width: parent.width
                        text: !cell.modelData.supported ? I18n.t(cell.modelData.reason) : cell.missing ? I18n.t("needs %1", [cell.modelData.kind === "video" ? "mpvpaper" : "linux-wallpaperengine"]) : (cell.modelData.dir === "" ? I18n.t("video") : I18n.t("Wallpaper Engine · %1", [cell.modelData.type]))
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.small - 1
                        color: !cell.modelData.supported || cell.missing ? Theme.colors.accent : Theme.colors.onSurfaceVariant
                        elide: Text.ElideRight
                    }
                }
            }
        }

        StateLayer {
            anchors.fill: frame
            radius: frame.radius
            enabled: cell.modelData.supported
            onClicked: root.picked(cell.index)
        }
    }
}
