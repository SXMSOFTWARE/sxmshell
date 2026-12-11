import QtQuick

// Keeps a sampling service running while this is alive and `active`: the
// service counts holders (acquire/release) and stops when none are left.
//
//   Hold { target: SystemUsage }                                   // always
//   Hold { target: Gpu; active: ShellState.controlCenterOpen }     // only open
QtObject {
    id: root

    required property var target
    property bool active: true
    property bool _held: false

    function _set(on) {
        if (on === _held || !target)
            return;
        _held = on;
        if (on)
            target.acquire();
        else
            target.release();
    }

    onActiveChanged: _set(active)
    Component.onCompleted: _set(active)
    Component.onDestruction: _set(false)
}
