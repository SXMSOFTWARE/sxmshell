pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import "views"
import "../../core/Moments.js" as Moments

// Cat Island: the morphing island with cat ears at the top centre of the
// Cat Island layout. Its state, by priority (core/Moments.js):
//   osd > notification > media > idle
// It grows and shrinks between states; the window is click-through outside
// the island (input mask).
WlrLayershell {
    id: root

    required property ShellScreen modelData

    readonly property int gap: Config.bar.floating ? Config.bar.margin : 0
    readonly property bool ears: (LayoutManager.forScreen(modelData.name).current.shells?.island?.ears ?? true) && gap >= 6
    readonly property real compactHeight: Config.bar.height - (ears ? 6 : 0)
    property bool expanded: false
    // Newest notification while it is being shown in the island.
    property var recent: null

    readonly property string islandState: Moments.islandState({
        osd: Osd.active,
        notification: recent !== null,
        media: Media.playing
    })
    // The width between the bar's side groups, centred on the screen: the
    // resting island (clock, player) keeps inside it so it never lies over
    // the bar's own buttons. A notification or the open player may reach
    // over them for the moment they show.
    readonly property var reach: ShellState.barReach[modelData.name] ?? null
    readonly property real room: reach && reach.right > reach.left ? Math.max(160, 2 * Math.min(width / 2 - reach.left, reach.right - width / 2) - 2 * Theme.spacing.sm) : 100000
    readonly property real targetWidth: {
        const pad = 2 * Theme.spacing.lg;
        switch (islandState) {
        case "osd":
            return osdView.implicitWidth + pad;
        case "notification":
            return Math.min(560, notificationView.implicitWidth + pad);
        case "media":
            return expanded ? mediaView.implicitWidth + pad : Math.min(room, mediaView.implicitWidth + pad);
        default:
            return idleView.implicitWidth + pad;
        }
    }
    readonly property real targetHeight: islandState === "notification" ? 96 : islandState === "media" && expanded ? 150 : compactHeight
    readonly property real islandWidth: shape.w
    // Width the active view lays its content out in (for the fit checks).
    readonly property real viewWidth: islandState === "media" ? mediaView.width : islandState === "notification" ? notificationView.width : islandState === "osd" ? osdView.width : idleView.width

    onIslandStateChanged: if (islandState !== "media") expanded = false

    // Expanded by a click, it folds back a moment after the pointer leaves
    // (unless it comes back in time).
    function pointerOver(inside) {
        if (inside)
            foldTimer.stop();
        else if (expanded)
            foldTimer.restart();
    }
    onExpandedChanged: if (!expanded) foldTimer.stop()
    Timer {
        id: foldTimer
        interval: 500
        onTriggered: root.expanded = false
    }

    // The calendar opens under the island: fold it back to the clock first.
    Connections {
        target: ShellState
        function onCalendarOpenChanged() {
            if (ShellState.calendarOpen) {
                root.recent = null;
                root.expanded = false;
            }
        }
    }

    screen: modelData
    namespace: "sxmshell-island"
    layer: WlrLayer.Top
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    implicitHeight: 200

    anchors {
        top: true
        left: true
        right: true
    }

    mask: Region {
        item: frame
    }

    Connections {
        target: Notifications

        function onArrived(notification, critical) {
            if (Notifications.dnd && !critical)
                return;
            root.recent = notification;
            recentTimer.restart();
            notification.closed.connect(() => {
                if (root.recent === notification)
                    root.recent = null;
            });
        }
    }

    Timer {
        id: recentTimer
        interval: Theme.hold(4000)
        onTriggered: root.recent = null
    }

    Item {
        id: frame

        x: Math.round((parent.width - width) / 2)
        y: root.gap + (root.ears ? 6 : 0) - shape.bodyTop
        width: shape.width
        height: shape.height

        Elevation {
            target: body
            blur: 18
            offset.y: 4
        }

        IslandShape {
            id: shape

            w: root.targetWidth
            h: root.targetHeight
            ears: root.ears

            Behavior on w {
                NumberAnimation {
                    duration: Theme.duration(380)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.anim.curve
                }
            }
            Behavior on h {
                NumberAnimation {
                    duration: Theme.duration(380)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.anim.curve
                }
            }
        }

        Item {
            id: body

            readonly property real radius: shape.radius

            y: shape.bodyTop
            width: shape.w
            height: shape.h
            clip: true

            // The glass light along the top; the silhouette draws its own outline.
            GlassRim {
                radius: body.radius
                rim: false
            }

            // Sees the pointer over the player's buttons too.
            HoverHandler {
                onHoveredChanged: root.pointerOver(hovered)
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                // Resting on the idle island (the clock) opens the
                // notification center.
                onContainsMouseChanged: ShellState.hoverNotifications(containsMouse && root.islandState === "idle", "center")
                onClicked: {
                    if (root.islandState === "media") {
                        root.expanded = !root.expanded;
                    } else if (root.islandState === "notification") {
                        root.recent = null;
                        ShellState.toggleNotifications("center");
                    } else if (root.islandState === "idle") {
                        ShellState.toggleCalendar();
                    }
                }
            }

            component StateView: Item {
                id: sv

                required property string name
                readonly property bool current: root.islandState === sv.name

                anchors.centerIn: parent
                opacity: current ? 1 : 0
                scale: current ? 1 : 0.92
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.anim.medium
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: Theme.anim.medium
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.anim.emphasizedDecel
                    }
                }
            }

            StateView {
                name: "idle"
                width: idleView.implicitWidth
                height: idleView.implicitHeight
                IdleView {
                    id: idleView
                }
            }
            StateView {
                name: "media"
                width: root.expanded ? mediaView.implicitWidth : Math.min(mediaView.implicitWidth, root.room - 2 * Theme.spacing.lg)
                height: mediaView.implicitHeight
                MediaView {
                    id: mediaView
                    expanded: root.expanded
                    anchors.fill: parent
                }
            }
            StateView {
                name: "notification"
                width: Math.min(560 - 2 * Theme.spacing.lg, notificationView.implicitWidth)
                height: notificationView.implicitHeight
                NotificationView {
                    id: notificationView
                    anchors.fill: parent
                    notification: root.recent
                }
            }
            StateView {
                name: "osd"
                width: osdView.implicitWidth
                height: osdView.implicitHeight
                OsdView {
                    id: osdView
                }
            }
        }
    }
}
