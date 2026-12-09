import QtQuick
import qs.components
import qs.themes

// Base for clickable bar sections: rounded hover area around a Row.
Item {
    id: root

    default property alias content: row.data
    property alias spacing: row.spacing
    property int horizontalPadding: Theme.spacing.sm
    property bool highlighted: false
    property alias hovered: layer.containsMouse
    property string tooltip: ""
    property var barWindow
    // Set `shown` (not `visible`) to hide a section; BarGroup collapses it.
    property bool shown: true

    signal clicked(var mouse)
    signal wheel(var event)

    implicitWidth: row.implicitWidth + horizontalPadding * 2
    implicitHeight: 32

    Rectangle {
        id: bg
        anchors.fill: parent
        anchors.topMargin: 2
        anchors.bottomMargin: 2
        radius: Theme.shape.medium
        color: root.highlighted ? Theme.colors.surfaceContainerHighest : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Theme.anim.medium
            }
        }

        StateLayer {
            id: layer
            tint: Theme.colors.onSurface
            onClicked: mouse => root.clicked(mouse)
            onWheel: event => root.wheel(event)
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm
    }

    Tooltip {
        target: layer
        text: root.tooltip
    }
}
