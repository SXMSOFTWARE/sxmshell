pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.components
import qs.components.identity
import qs.integrations
import qs.themes

// SxMcenter: quick settings panel. Opens on the focused screen, next to the
// bar. Pages are loaded by URL so an unavailable backend (e.g. no Bluetooth
// module) only affects its own page.
OverlayWindow {
    id: root

    readonly property bool barBottom: LayoutManager.panelEdge === "bottom"
    readonly property int edge: LayoutManager.panelInset

    screen: pinnedScreen
    namespace: "sxmshell-controlcenter"
    open: ShellState.controlCenterOpen
    onDismissed: ShellState.controlCenterOpen = false

    Elevation {
        target: panel
    }

    Rectangle {
        id: panel

        readonly property real maxHeight: root.height - root.edge - Theme.spacing.lg

        anchors.right: parent.right
        anchors.rightMargin: Config.bar.margin
        y: root.barBottom ? root.height - root.edge - height : root.edge
        width: Config.controlCenter.width
        height: Math.min(maxHeight, pages.implicitHeight + Theme.spacing.lg * 2)
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
        clip: true

        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.94
        transformOrigin: root.barBottom ? Item.BottomRight : Item.TopRight

        DripEdge {
            seed: 2
            minIntensity: "full"
            visible: active && !root.barBottom
        }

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
        Behavior on height {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }

        // Swallow clicks so they don't reach the dismiss area behind.
        MouseArea {
            anchors.fill: parent
        }

        FocusScope {
            anchors.fill: parent
            focus: root.open
            Keys.onEscapePressed: {
                if (ShellState.controlCenterPage !== "main")
                    ShellState.controlCenterPage = "main";
                else
                    ShellState.controlCenterOpen = false;
            }

            Flickable {
                id: flick
                anchors.fill: parent
                anchors.margins: Theme.spacing.lg
                contentHeight: pages.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                Loader {
                    id: pages

                    readonly property var files: ({
                            "main": "pages/MainPage.qml",
                            "network": "pages/NetworkPage.qml",
                            "bluetooth": "pages/BluetoothPage.qml",
                            "audio": "pages/AudioPage.qml",
                            "vpn": "pages/VpnPage.qml",
                            "profile": "pages/ProfilePage.qml",
                            "timer": "pages/TimerPage.qml",
                            "phone": "pages/PhonePage.qml",
                            "processes": "pages/ProcessesPage.qml"
                        })

                    width: flick.width
                    active: root.shown
                    source: files[ShellState.controlCenterPage] ?? files.main

                    onStatusChanged: if (status === Loader.Error)
                        ShellState.controlCenterPage = "main"
                }
            }
        }
    }
}
