import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.services

// Discord records the microphone and Firefox holds the camera: the bar
// shows both in the accent, the tooltip names them; nothing shows before.
// The camera is polled every 4 s, so the check waits for the second poll.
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
            Pipewire.nodes.values = Pipewire.nodes.values.concat([meter, discord]);
        }
    }
    property Timer after: Timer {
        interval: 4900
        running: true
        onTriggered: {
            root.checked = true;
            if (JSON.stringify(Privacy.mic) !== '["Discord"]')
                console.warn("mic:", JSON.stringify(Privacy.mic));
            if (JSON.stringify(Privacy.camera) !== '["firefox"]')
                console.warn("camera:", JSON.stringify(Privacy.camera));
            if (Privacy.summary !== "Microphone: Discord\nCamera: firefox")
                console.warn("summary:", Privacy.summary);
        }
    }

    function run() {
        StubProcesses.outputs = [{ match: "camera-users.sh", out: "firefox\n", delay: 200 }].concat(StubProcesses.outputs);
    }
}
