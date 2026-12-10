import QtQuick
// Reads a stub menu handle's entries (stubEntries) like Quickshell's opener.
QtObject {
    property var menu: null
    readonly property QtObject children: QtObject {
        readonly property var values: menu && menu.stubEntries ? menu.stubEntries : []
    }
}
