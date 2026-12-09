import QtQuick
QtObject {
    property string name
    property string address: "AA:BB:CC:DD:EE:FF"
    property string icon
    property bool connected: false
    property bool paired: false
    property bool pairing: false
    property bool batteryAvailable: false
    property real battery: 0
    property int state: connected ? 1 : 0
    function connect() { connected = true; }
    function disconnect() { connected = false; }
    function pair() { paired = true; }
    function forget() { paired = false; }
}
