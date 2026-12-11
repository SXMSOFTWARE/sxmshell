pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.integrations
import qs.themes

// Hyprland workspaces as mono numbers (or small dots): the active one is
// full white with an accent underline, occupied ones are grey, empty ones
// faint. Scroll to cycle.
Item {
    id: root

    property var barWindow
    readonly property var screen: barWindow?.screen ?? null
    readonly property var existing: Config.workspaces.perMonitor ? Compositor.workspacesOn(screen) : Compositor.workspaces
    readonly property int active: Config.workspaces.perMonitor ? Compositor.activeWorkspaceOn(screen) : Compositor.activeWorkspace
    readonly property var occupied: existing.filter(w => w.id > 0).map(w => w.id)
    readonly property int count: Math.max(Config.workspaces.count, active, ...occupied)
    readonly property int cell: Config.workspaces.showNumbers ? 20 : 12

    property bool shown: Compositor.isHyprland || Config.workspaces.showEmpty
    implicitWidth: row.implicitWidth + Theme.spacing.sm * 2
    implicitHeight: 32

    WheelHandler {
        onWheel: event => Compositor.cycleWorkspace(event.angleDelta.y < 0 ? 1 : -1)
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 0

        Repeater {
            id: cells
            model: root.count

            Item {
                id: ws

                required property int index
                readonly property int wsId: index + 1
                readonly property bool isActive: root.active === wsId
                readonly property bool isOccupied: root.occupied.indexOf(wsId) >= 0
                readonly property color ink: isActive ? Theme.colors.onSurface : isOccupied ? Theme.colors.onSurfaceVariant : Theme.alpha(Theme.colors.outline, 0.6)

                visible: Config.workspaces.showEmpty || isActive || isOccupied
                width: root.cell
                height: 24
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    anchors.centerIn: parent
                    visible: Config.workspaces.showNumbers
                    text: ws.wsId
                    color: ws.ink
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.label
                    font.weight: ws.isActive ? Font.Medium : Font.Normal

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.anim.fast
                        }
                    }
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: !Config.workspaces.showNumbers
                    width: 4
                    height: 4
                    radius: 2
                    color: ws.ink
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.switchWorkspace(ws.wsId)
                }
            }
        }
    }

    // Accent underline under the active workspace: slides between cells,
    // the leading edge first, so it stretches on the way and settles.
    Rectangle {
        id: line
        readonly property Item target: {
            for (let i = 0; i < cells.count; i++) {
                const c = cells.itemAt(i);
                if (c && c.isActive)
                    return c;
            }
            return null;
        }
        readonly property real cx: target ? row.x + target.x + target.width / 2 : 0
        property real lx: 0
        property real rx: 0
        property bool forward: true
        property bool ready: false
        onCxChanged: {
            forward = cx >= (lx + rx) / 2;
            lx = cx - 5;
            rx = cx + 5;
        }
        Component.onCompleted: {
            lx = cx - 5;
            rx = cx + 5;
            Qt.callLater(() => line.ready = true);
        }

        visible: target !== null && target.visible
        x: lx
        width: Math.max(10, rx - lx)
        height: 2
        radius: 1
        color: Theme.colors.accent
        y: row.y + row.height / 2 + 9

        Behavior on lx {
            enabled: line.ready
            NumberAnimation {
                duration: line.forward ? Theme.anim.medium * 1.3 : Theme.anim.medium * 0.7
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }
        Behavior on rx {
            enabled: line.ready
            NumberAnimation {
                duration: line.forward ? Theme.anim.medium * 0.7 : Theme.anim.medium * 1.3
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }
    }
}
