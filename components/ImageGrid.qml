pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.themes
import "../core/Profile.js" as P

// Thumbnails of the pictures in some folders (two levels deep, newest
// first). Used by the profile photo and wallpaper pickers.
GridView {
    id: root

    property list<string> folders: []
    property string selected: ""
    property int columns: 6
    property real ratio: 1 // cell height / width
    property bool round: false
    property int limit: 120
    readonly property bool empty: count === 0 && !lister.running

    signal picked(string path)

    function reload() {
        lister.running = false;
        lister.running = true;
    }

    cellWidth: Math.floor(width / columns)
    cellHeight: Math.floor(cellWidth * ratio)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: []

    Component.onCompleted: reload()
    onFoldersChanged: reload()

    Process {
        id: lister
        command: ["sh", "-c", "for d in \"$@\"; do [ -d \"$d\" ] && find \"$d\" -maxdepth 2 -type f -printf '%T@ %p\\n' 2>/dev/null; done", "sh"].concat(root.folders.map(f => P.expandHome(f, Paths.home)))
        stdout: StdioCollector {
            onStreamFinished: root.model = P.imageFiles(text).slice(0, root.limit)
        }
    }

    delegate: Item {
        id: cell

        required property string modelData
        readonly property bool current: modelData === root.selected
        width: root.cellWidth
        height: root.cellHeight

        Rectangle {
            id: frame
            anchors.fill: parent
            anchors.margins: 4
            radius: root.round ? width / 2 : Theme.shape.medium
            color: Theme.colors.surfaceContainerHigh
            border.width: cell.current ? 2 : 1
            border.color: cell.current ? Theme.colors.onSurface : Theme.alpha(Theme.colors.onSurface, 0.08)

            RoundedImage {
                anchors.fill: parent
                anchors.margins: cell.current ? 3 : 1
                radius: root.round ? width / 2 : frame.radius - anchors.margins
                source: "file://" + cell.modelData
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                onClicked: {
                    root.selected = cell.modelData;
                    root.picked(cell.modelData);
                }
            }
        }
    }
}
