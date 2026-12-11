import QtQuick
QtObject {
    property string name
    property string address: "AA:BB:CC:DD:EE:FF"
    property string icon
    property bool connected: false
    property bool paired: false
    property bool pairing: false
    property bool trusted: false
    // A device that never finishes pairing (it wants a code).
    property bool failPair: false
    property bool batteryAvailable: false
    property real battery: 0
    property int state: connected ? 1 : 0
    function connect() { connected = true; }
    function disconnect() { connected = false; }
    function pair() {
        pairing = true;
        if (!failPair)
            paired = true;
        pairing = false;
    }
    function forget() { paired = false; }
}
