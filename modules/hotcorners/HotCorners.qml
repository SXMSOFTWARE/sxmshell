pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.integrations
import qs.services

// Hot corners: resting the pointer in a screen corner for a moment runs
// the action chosen in Settings -> Windows. Not while a window is
// fullscreen (a game's corner is not a request).
Scope {
    id: root

    readonly property bool active: Config.hotCorners.enabled && !(Compositor.activeToplevel?.fullscreen ?? false)
    readonly property var corners: [
        { id: "topLeft", top: true, left: true },
        { id: "topRight", top: true, left: false },
        { id: "bottomLeft", top: false, left: true },
        { id: "bottomRight", top: false, left: false }
    ]

    // none | overview | launcher | controlcenter | notifications | switcher |
    // lock | screenshot | settings
    function run(action) {
        switch (action) {
        case "overview":
            ShellState.toggleOverview();
            break;
        case "launcher":
            ShellState.toggleLauncher();
            break;
        case "controlcenter":
            ShellState.toggleControlCenter();
            break;
        case "notifications":
            ShellState.toggleNotifications();
            break;
        case "switcher":
            ShellState.switcher(1);
            break;
        case "lock":
            Session.lock();
            break;
        case "screenshot":
            ShellState.toggleScreenshot();
            break;
        case "settings":
            ShellState.toggleSettings();
            break;
        }
    }

    Variants {
        model: root.active ? Quickshell.screens : []

        Scope {
            id: perScreen
            required property var modelData

            Variants {
                model: root.corners.filter(c => (Config.hotCorners[c.id] || "none") !== "none")

                WlrLayershell {
                    id: corner
                    required property var modelData
                    objectName: "hotCorner-" + modelData.id

                    screen: perScreen.modelData
                    namespace: "sxmshell-hotcorner"
                    layer: WlrLayer.Overlay
                    exclusionMode: ExclusionMode.Ignore
                    keyboardFocus: WlrKeyboardFocus.None
                    color: "transparent"
                    implicitWidth: 3
                    implicitHeight: 3
                    anchors {
                        top: corner.modelData.top
                        bottom: !corner.modelData.top
                        left: corner.modelData.left
                        right: !corner.modelData.left
                    }

                    function fire() {
                        root.run(Config.hotCorners[modelData.id]);
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: dwell.restart()
                        onExited: dwell.stop()
                    }
                    Timer {
                        id: dwell
                        interval: Math.max(0, Config.hotCorners.delay)
                        onTriggered: corner.fire()
                    }
                }
            }
        }
    }
}
