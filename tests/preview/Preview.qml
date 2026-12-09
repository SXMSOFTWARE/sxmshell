import QtQuick
import QtQuick.Window
import Quickshell

// Fake 1920x1080 desktop that hosts the shell's layer-shell windows.
Window {
    id: desktop

    property var shell: null
    // Layer-shell windows are composited here (promo zoom insets read it).
    property alias layerHost: layerHost
    // Wallpaper tints; the promo binds these to the theme accent.
    property color tint: "#ff2d55"
    property color tintDeep: "#3b0a17"
    property color frameColor: "#dc143c"

    width: StubDesktop.screenWidth
    height: StubDesktop.screenHeight
    visible: true
    color: "#140409"

    // Wallpaper stand-in
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0; color: wallpaper.c1 }
            GradientStop { position: 0.55; color: wallpaper.c2 }
            GradientStop { position: 1; color: wallpaper.c3 }
        }
        QtObject {
            id: wallpaper
            property color c1: desktop.tintDeep
            property color c2: "#1a0a12"
            property color c3: "#0b0710"
        }
        Rectangle {
            x: parent.width * 0.55
            y: parent.height * 0.18
            width: 700
            height: 700
            radius: 350
            opacity: 0.35
            gradient: Gradient {
                GradientStop { position: 0; color: desktop.tint }
                GradientStop { position: 1; color: "transparent" }
            }
        }
        // Fake windows so translucency is visible
        Rectangle {
            x: 140; y: 120; width: 900; height: 600; radius: 12
            color: "#1d1b22"; border.color: desktop.frameColor; border.width: 2
            Text { x: 24; y: 20; color: "#b9a6ad"; font.family: "JetBrains Mono"; font.pixelSize: 15; text: "~/projects/sxmshell — nvim shell.qml\n\nShellRoot {\n    Main {}\n}" }
        }
    }

    Item {
        id: layerHost
        anchors.fill: parent
    }

    function adopt() {
        for (let i = 0; i < StubDesktop.windows.length; i++) {
            const w = StubDesktop.windows[i];
            if (w.contentItem.parent !== layerHost)
                w.contentItem.parent = layerHost;
        }
    }

    Connections {
        target: StubDesktop
        function onWindowsChanged() {
            desktop.adopt();
        }
    }
}
