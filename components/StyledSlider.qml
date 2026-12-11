import QtQuick
import QtQuick.Controls
import qs.themes

// Thin slider: icon on the left, 4 px track, value on the right in mono.
Slider {
    id: root

    property string icon: ""
    property bool iconClickable: false
    property bool showValue: true
    property string valueText: Math.round(visualPosition * 100)
    property bool muted: false
    signal iconClicked

    from: 0
    to: 1
    implicitHeight: 32
    leftPadding: icon !== "" ? 32 : 0
    rightPadding: showValue ? 40 : 0

    background: Item {
        x: root.leftPadding
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: root.availableWidth
        height: 4

        Rectangle {
            anchors.fill: parent
            radius: 2
            color: Theme.alpha(Theme.colors.onSurface, 0.12)
        }
        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            radius: 2
            color: root.muted ? Theme.colors.outline : Theme.colors.onSurface
        }
    }

    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: 12
        height: 12
        radius: 6
        color: root.muted ? Theme.colors.outline : Theme.colors.onSurface
        scale: root.pressed ? 1.15 : root.hovered ? 1.08 : 1
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.colors.accent

        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.fast
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        x: 0
        width: 20
        icon: root.icon
        visible: root.icon !== ""
        size: 18
        color: Theme.colors.onSurfaceVariant

        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            enabled: root.iconClickable
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }

    Text {
        visible: root.showValue
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        horizontalAlignment: Text.AlignRight
        text: root.valueText
        color: Theme.colors.onSurfaceVariant
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.label
        font.features: ({ "tnum": 1 })
    }
}
