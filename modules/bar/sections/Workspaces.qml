pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.integrations
import qs.themes

// Hyprland workspace indicators. The active workspace stretches into a pill,
// occupied ones show a dot, empty ones are faint. Scroll to cycle.
Item {
    id: root

    property var barWindow
    readonly property var screen: barWindow?.screen ?? null
    readonly property var existing: Config.workspaces.perMonitor ? Compositor.workspacesOn(screen) : Compositor.workspaces
    readonly property int active: Config.workspaces.perMonitor ? Compositor.activeWorkspaceOn(screen) : Compositor.activeWorkspace
    readonly property var occupied: existing.filter(w => w.id > 0).map(w => w.id)
    readonly property int count: Math.max(Config.workspaces.count, active, ...occupied)
    readonly property int dot: 10

    property bool shown: Compositor.isHyprland || Config.workspaces.showEmpty
    implicitWidth: row.implicitWidth + Theme.spacing.sm * 2
    implicitHeight: 32

    WheelHandler {
        onWheel: event => Compositor.cycleWorkspace(event.angleDelta.y < 0 ? 1 : -1)
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: root.count

            Item {
                id: ws

                required property int index
                readonly property int wsId: index + 1
                readonly property bool isActive: root.active === wsId
                readonly property bool isOccupied: root.occupied.indexOf(wsId) >= 0

                visible: Config.workspaces.showEmpty || isActive || isOccupied
                width: isActive ? root.dot * 3.2 : (Config.workspaces.showNumbers ? 18 : root.dot)
                height: Config.workspaces.showNumbers ? 18 : root.dot
                anchors.verticalCenter: parent.verticalCenter

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.anim.medium
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.anim.emphasizedDecel
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: ws.isActive ? Theme.colors.accent : ws.isOccupied ? Theme.colors.onSurfaceVariant : Theme.colors.outlineVariant
                    opacity: ws.isActive || ws.isOccupied ? 1 : 0.8

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.anim.medium
                        }
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: Config.workspaces.showNumbers
                    text: ws.wsId
                    font.pixelSize: Theme.font.small
                    font.weight: Font.Bold
                    color: ws.isActive ? Theme.colors.onAccent : Theme.colors.surface
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.switchWorkspace(ws.wsId)
                }
            }
        }
    }
}
