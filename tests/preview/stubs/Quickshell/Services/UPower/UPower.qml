pragma Singleton
import QtQuick
QtObject {
    property bool onBattery: true
    property QtObject displayDevice: QtObject {
        property bool isLaptopBattery: true
        property real percentage: 0.76
        property int state: UPowerDeviceState.Discharging
        property real timeToEmpty: 15840
        property real timeToFull: 0
    }
}
