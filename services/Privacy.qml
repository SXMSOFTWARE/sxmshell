pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core
import "../core/Privacy.js" as P

// Microphone, camera and screen-sharing use. The microphone and the screen
// come from PipeWire as they change; the camera (most apps open /dev/video
// directly) is checked every few seconds while the shell runs.
Singleton {
    id: root

    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream)
    readonly property var nodes: streams.map(n => ({
                isStream: true,
                isSink: n.isSink,
                audio: !!n.audio,
                name: n.name ?? "",
                props: n.properties ?? {}
            }))
    readonly property var mic: P.micApps(nodes)
    readonly property bool screen: P.screenShare(nodes)
    property var camera: []
    readonly property bool active: mic.length > 0 || camera.length > 0 || screen
    readonly property string summary: P.summary({ mic: mic, camera: camera, screen: screen })

    // Node properties are only filled in for bound nodes.
    PwObjectTracker {
        objects: root.streams
    }

    Timer {
        running: true
        repeat: true
        triggeredOnStart: true
        interval: 4000
        onTriggered: if (!cam.running)
            cam.running = true
    }

    Process {
        id: cam
        command: ["sh", Paths.script("camera-users.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = P.parseCamera(text);
                if (JSON.stringify(list) !== JSON.stringify(root.camera))
                    root.camera = list;
            }
        }
    }
}
