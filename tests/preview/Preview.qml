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
    property color tint: "#2a2b31"
    property color tintDeep: "#1b1c21"
    property color frameColor: "#34353b"

    width: StubDesktop.screenWidth
    height: StubDesktop.screenHeight
    visible: true
    color: "#0c0c0e"

    // Wallpaper stand-in: dusk over layered ridges, in greys.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0; color: "#101114" }
            GradientStop { position: 0.6; color: "#1d1e23" }
            GradientStop { position: 1; color: "#0c0c0e" }
        }

        Repeater {
            model: [
                { y: 0.58, c: desktop.tintDeep, pts: [0, 0.10, 0.12, 0.02, 0.25, 0.08, 0.41, -0.03, 0.55, 0.06, 0.70, 0.0, 0.84, 0.07, 1, 0.02] },
                { y: 0.68, c: "#16171b", pts: [0, 0.05, 0.18, -0.02, 0.33, 0.06, 0.50, 0.01, 0.63, 0.08, 0.79, -0.01, 1, 0.06] },
                { y: 0.80, c: "#101013", pts: [0, 0.0, 0.22, 0.06, 0.38, 0.01, 0.57, 0.07, 0.74, 0.02, 1, 0.05] }
            ]
            Canvas {
                required property var modelData
                anchors.fill: parent
                onPaint: {
                    const g = getContext("2d");
                    const W = width, H = height, d = modelData, p = d.pts;
                    g.reset();
                    g.fillStyle = d.c;
                    g.beginPath();
                    g.moveTo(0, H);
                    for (let i = 0; i < p.length; i += 2)
                        g.lineTo(p[i] * W, (d.y + p[i + 1]) * H);
                    g.lineTo(W, H);
                    g.closePath();
                    g.fill();
                }
            }
        }

        // A terminal so translucency has something behind it.
        Rectangle {
            x: 140; y: 120; width: 900; height: 600; radius: 10
            color: "#16171a"; border.color: desktop.frameColor; border.width: 1
            Text {
                x: 24; y: 20
                color: "#a1a1a6"
                font.family: "JetBrains Mono"; font.pixelSize: 15
                textFormat: Text.PlainText
                text: "~/projects/sxmshell  main\n❯ checkupdates | wc -l\n12\n❯ nvim shell.qml\n\nShellRoot {\n    Main {}\n}"
            }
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
