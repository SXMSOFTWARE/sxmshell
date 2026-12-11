import QtQuick
import QtQuick.Layouts
import qs.themes

// A column whose height follows its content smoothly: things folding open
// or shut, a card leaving and the rest closing the gap.
//     Collapse { Layout.fillWidth: true; Repeater { ... } }
Item {
    id: root

    default property alias content: column.data
    property alias spacing: column.spacing

    implicitWidth: column.implicitWidth
    implicitHeight: shownHeight
    property real shownHeight: column.implicitHeight
    clip: grow.running

    Behavior on shownHeight {
        enabled: root._ready
        NumberAnimation {
            id: grow
            duration: Theme.anim.medium
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.anim.standard
        }
    }
    // No animation for the first layout.
    property bool _ready: false
    Component.onCompleted: Qt.callLater(() => root._ready = true)

    ColumnLayout {
        id: column
        width: root.width
        spacing: 0
    }
}
