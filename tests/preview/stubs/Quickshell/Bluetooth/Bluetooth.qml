pragma Singleton
import QtQuick
QtObject {
    property QtObject defaultAdapter: QtObject {
        property bool enabled: true
        property bool discovering: false
        property int state: enabled ? 0 : 1
        property QtObject devices: QtObject {
            property list<QtObject> values: [
                StubBtDevice { name: "WH-1000XM5"; address: "AA:00:00:00:00:01"; icon: "audio-headset"; connected: true; paired: true; batteryAvailable: true; battery: 0.8 },
                StubBtDevice { name: "MX Master 3S"; address: "AA:00:00:00:00:02"; icon: "input-mouse"; paired: true },
                StubBtDevice { name: "Pixel 9"; address: "AA:00:00:00:00:09"; icon: "phone" }
            ]
        }
    }
}
