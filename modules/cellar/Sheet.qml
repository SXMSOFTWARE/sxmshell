import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.themes

// A dialog inside the SxMcellar window: the window dims, a card comes up
// from a little below. Esc or a click on the dimmed part closes it.
Item {
    id: root

    property bool open: false
    property string title: ""
    property string subtitle: ""
    property real cardWidth: 520
    default property alias content: body.data
    // Buttons at the bottom right.
    property alias actions: actionRow.data
    signal closed

    function close() {
        open = false;
        closed();
    }

    anchors.fill: parent
    z: 50
    visible: open || fade.running || card.opacity > 0
    onOpenChanged: if (open)
        card.forceActiveFocus()

    Rectangle {
        anchors.fill: parent
        color: Theme.colors.scrim
        opacity: root.open ? 0.45 : 0
        Behavior on opacity {
            NumberAnimation {
                id: fade
                duration: Theme.anim.medium
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: root.open
            onClicked: root.close()
        }
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((parent.height - height) / 2) + (root.open ? 0 : Theme.anim.travel)
        width: Math.min(root.cardWidth, parent.width - 48)
        height: Math.min(column.implicitHeight + Theme.spacing.xl * 2, parent.height - 48)
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        border.width: 1
        border.color: Theme.hairline(0.10)
        clip: true
        focus: root.open
        opacity: root.open ? 1 : 0
        Keys.onEscapePressed: root.close()

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.emphasizedDecel
            }
        }

        GlassRim {
            radius: parent.radius
        }
        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: Theme.spacing.xl
            spacing: Theme.spacing.lg

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                StyledText {
                    Layout.fillWidth: true
                    text: root.title
                    font.pixelSize: Theme.font.headline
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: root.subtitle !== ""
                    text: root.subtitle
                    wrapMode: Text.Wrap
                    color: Theme.colors.onSurfaceVariant
                }
            }

            // Scrolls when the window is too short for it.
            Flickable {
                id: scroller
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: body.implicitHeight
                contentWidth: width
                contentHeight: body.implicitHeight
                clip: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                ColumnLayout {
                    id: body
                    width: scroller.width
                    spacing: Theme.spacing.md
                }
            }

            RowLayout {
                id: actionRow
                Layout.alignment: Qt.AlignRight
                spacing: Theme.spacing.sm
            }
        }
    }
}
