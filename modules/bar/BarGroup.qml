pragma ComponentBehavior: Bound

import QtQuick
import qs.core
import qs.components
import qs.themes
import qs.config
import qs.services

// A row of bar sections. Each section is loaded by URL so a failing one
// (missing hardware, missing optional Quickshell module) just disappears.
Item {
    id: root

    property var sections: []
    property var barWindow
    property bool island: true
    readonly property var focusKeep: ["launcher", "workspaces", "clock", "privacy", "status", "battery", "keyboard", "controlcenter"]

    readonly property int padding: island ? Theme.spacing.xs : 0
    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Config.bar.height
    readonly property bool empty: row.shownCount === 0
    visible: !empty

    Elevation {
        target: bg
        blur: 16
        offset.y: 3
        visible: root.island && !root.empty
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        visible: root.island
        radius: Theme.shape.large
        color: Theme.colors.panel
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
    }

    Row {
        id: row

        property int shownCount: 0

        anchors.centerIn: parent
        spacing: Theme.spacing.xxs
        height: parent.height - root.padding * 2

        Repeater {
            model: root.sections

            Loader {
                id: loader

                required property string modelData

                height: row.height
                source: Registry.barSection(modelData)
                asynchronous: false
                // Sections hide themselves with `shown`, never `visible`:
                // an item's effective visibility depends on its parents', so
                // binding the loader to it would deadlock at false.
                readonly property bool shown: status === Loader.Ready && item !== null && (item.shown ?? true)

                // A focus session keeps the bar quiet: only what is needed
                // to work stays (Config.focus.slimBar).
                readonly property bool quieted: Focus.active && Config.focus.slimBar && root.focusKeep.indexOf(modelData) < 0
                visible: shown && !quieted
                width: shown && !quieted ? item.implicitWidth : 0
                onShownChanged: row.shownCount += shown ? 1 : -1
                Component.onDestruction: if (shown)
                    row.shownCount -= 1

                onLoaded: {
                    if (item.hasOwnProperty("barWindow"))
                        item.barWindow = Qt.binding(() => root.barWindow);
                    item.height = Qt.binding(() => loader.height);
                }
                onStatusChanged: if (status === Loader.Error)
                    console.warn("[sxmshell] bar section failed:", modelData)
            }
        }
    }
}
