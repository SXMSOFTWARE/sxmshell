import QtQuick
import qs.components.icons
import qs.themes
import "../../../components/icons/CatIcons.js" as CatIcons

// Gallery of the cat icon set at 48 px and 20 px.
Rectangle {
    property int grabAt: 600

    function run() {
    }

    x: 160
    y: 300
    width: 1600
    height: 330
    radius: 28
    color: Theme.colors.surfaceContainer

    Grid {
        anchors.centerIn: parent
        columns: 8
        spacing: 26

        Repeater {
            model: Object.keys(CatIcons.icons)

            Column {
                id: cell

                required property string modelData
                width: 150
                spacing: 6

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 14
                    CatIcon {
                        name: cell.modelData
                        size: 48
                        color: Theme.colors.onSurface
                    }
                    CatIcon {
                        anchors.bottom: parent.bottom
                        name: cell.modelData
                        size: 20
                        color: Theme.colors.primary
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: cell.modelData
                    color: Theme.colors.onSurfaceVariant
                    font.pixelSize: 13
                }
            }
        }
    }
}
