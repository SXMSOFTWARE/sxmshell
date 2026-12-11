pragma Singleton

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core
import "../core/Privacy.js" as P

// Microphone, camera and screen-sharing use. The microphone, the screen and
// cameras opened through PipeWire come from PipeWire as they change. Apps
// that open /dev/video directly are found by a scan every few seconds, which
// only runs while a /dev/video* device exists.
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
    readonly property var pwCamera: P.cameraApps(nodes)
    property var v4l2Camera: []
    readonly property var camera: P.unique(pwCamera.concat(v4l2Camera))
    readonly property bool active: mic.length > 0 || camera.length > 0 || screen
    readonly property string summary: P.summary({ mic: mic, camera: camera, screen: screen })

    // Node properties are only filled in for bound nodes.
    PwObjectTracker {
        objects: root.streams
    }

    // /dev/video* devices, watched without starting a process.
    FolderListModel {
        id: videoDevices
        folder: "file:///dev"
        nameFilters: ["video*"]
        showDirs: false
        showHidden: true
    }
    property bool hasCameraDevice: videoDevices.count > 0
    onHasCameraDeviceChanged: if (!hasCameraDevice)
        v4l2Camera = []

    Timer {
        running: root.hasCameraDevice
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
                if (JSON.stringify(list) !== JSON.stringify(root.v4l2Camera))
                    root.v4l2Camera = list;
            }
        }
    }
}
