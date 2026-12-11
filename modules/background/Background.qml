pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.services
import qs.themes

// The wallpaper, drawn by the shell on each screen's background layer
// (wallpaper.backend "shell"): no swww or hyprpaper needed. A new picture
// fades in over the old one. Right-click on the desktop opens its menu
// (a see-through window above the wallpaper, below the desktop widgets).
Scope {
    Variants {
        model: Wallpaper.shellDraws ? Quickshell.screens : []

        WlrLayershell {
            id: win
            required property var modelData

            screen: modelData
            namespace: "sxmshell-background"
            layer: WlrLayer.Background
            exclusionMode: ExclusionMode.Ignore
            keyboardFocus: WlrKeyboardFocus.None
            // A live wallpaper (mpvpaper / linux-wallpaperengine) starts later
            // and lies above this; the picture stays under it (its still),
            // so a player that fails or is slow leaves no empty screen.
            color: Theme.colors.surface

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            readonly property string path: Wallpaper.wallpaperFor(modelData.name)
            // Two pictures: the one showing and the one fading in over it.
            property bool useA: true
            readonly property string showing: String((useA ? a : b).source)
            onPathChanged: show(path)
            Component.onCompleted: show(path)

            function show(p) {
                const next = useA ? b : a;
                const instant = Wallpaper.lastTransition === "none" || !Theme.anim.enabled || (a.source == "" && b.source == "");
                next.source = p.startsWith("/") ? "file://" + p : p;
                next.instant = instant;
                useA = !useA;
            }

            Picture {
                id: a
                front: win.useA
            }
            Picture {
                id: b
                front: !win.useA
            }
        }
    }

    // Right-click on the desktop, whatever draws the wallpaper: the shell,
    // swww, or a live player (mpvpaper, linux-wallpaperengine), which starts
    // later and so lies above the shell's background, taking the clicks. A
    // see-through window on the layer above the wallpapers catches them. It
    // is made before the desktop widgets (Main.qml loads this first), so they
    // stay above it; windows are above both.
    Variants {
        model: Quickshell.screens

        WlrLayershell {
            id: desk
            required property var modelData

            function rightClick(x, y) {
                DesktopMenu.open(desk.modelData, x, y);
            }

            screen: modelData
            namespace: "sxmshell-desktop"
            layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Ignore
            keyboardFocus: WlrKeyboardFocus.None
            color: "transparent"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: mouse => desk.rightClick(mouse.x, mouse.y)
            }
        }
    }

    component Picture: Image {
        property bool front: false
        property bool instant: true
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        // Decoded at the screen size: a 4K picture is not kept at full size.
        sourceSize: parent ? Qt.size(parent.width * Screen.devicePixelRatio, parent.height * Screen.devicePixelRatio) : undefined
        z: front ? 1 : 0
        opacity: front && status === Image.Ready ? 1 : (front ? 0 : 1)
        Behavior on opacity {
            enabled: !instant
            NumberAnimation {
                duration: Theme.anim.slow * 2
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }
    }
}
