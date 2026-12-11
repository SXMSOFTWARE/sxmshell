import QtQuick
import Quickshell
// ext-idle-notify stub: listed in StubDesktop.idleMonitors; a state sets
// isIdle by hand.
QtObject {
    id: m
    property bool enabled: true
    property real timeout: 0
    property bool respectInhibitors: true
    property bool isIdle: false
    Component.onCompleted: StubDesktop.idleMonitors = StubDesktop.idleMonitors.concat([m])
}
