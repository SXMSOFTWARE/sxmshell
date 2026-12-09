pragma Singleton
import QtQuick
QtObject {
    property QtObject defaultAdapter: QtObject {
        property bool enabled: true
        property bool discovering: false
        property QtObject devices: QtObject {
            property list<QtObject> values: [
                StubBtDevice { name: "WH-1000XM5"; icon: "audio-headset"; connected: true; paired: true; batteryAvailable: true; battery: 0.8 },
                StubBtDevice { name: "MX Master 3S"; icon: "input-mouse"; paired: true },
                StubBtDevice { name: "Pixel 9"; icon: "phone" }
            ]
        }
    }
}
