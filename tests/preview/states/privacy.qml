import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.services

// Discord records the microphone, Zoom takes the camera through PipeWire and
// Firefox holds /dev/video0: the bar shows both in the accent, the tooltip
// names them; nothing shows before. The /dev/video scan only runs while a
// camera device exists, so the state says one appeared.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 5000
    property int finishAt: 5400

    property Component nodeType: Component {
        PwNode {}
    }

    property Timer before: Timer {
        interval: 300
        running: true
        onTriggered: {
            if (Privacy.active)
                console.warn("privacy active with nothing recording:", Privacy.summary);
            const meter = root.nodeType.createObject(root, { name: "pavucontrol", isStream: true, isSink: false, properties: { "media.class": "Stream/Input/Audio", "media.name": "Peak detect", "application.name": "pavucontrol" } });
            const discord = root.nodeType.createObject(root, { name: "Discord", isStream: true, isSink: false, properties: { "media.class": "Stream/Input/Audio", "application.name": "Discord" } });
            const zoom = root.nodeType.createObject(root, { name: "zoom", isStream: true, isSink: false, properties: { "media.class": "Stream/Input/Video", "application.name": "Zoom" } });
            Pipewire.nodes.values = Pipewire.nodes.values.concat([meter, discord, zoom]);
            Privacy.hasCameraDevice = true;
        }
    }
    property Timer after: Timer {
        interval: 4900
        running: true
        onTriggered: {
            root.checked = true;
            if (JSON.stringify(Privacy.mic) !== '["Discord"]')
                console.warn("mic:", JSON.stringify(Privacy.mic));
            if (JSON.stringify(Privacy.camera) !== '["Zoom","firefox"]')
                console.warn("camera:", JSON.stringify(Privacy.camera));
            if (Privacy.summary !== "Microphone: Discord\nCamera: Zoom, firefox")
                console.warn("summary:", Privacy.summary);
        }
    }

    function run() {
        StubProcesses.outputs = [{ match: "camera-users.sh", out: "firefox\n", delay: 200 }].concat(StubProcesses.outputs);
    }
}
