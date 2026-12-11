import QtQuick
import qs.core

// One popup at a time, even when a popup is opened by setting its property
// directly (IPC, a module): the one open before closes, and
// ShellState.openPopup names the one on screen.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1200
    property int finishAt: 2000

    function run() {
        ShellState.launcherOpen = true;
        ShellState.calendarOpen = true;
        if (ShellState.launcherOpen || ShellState.openPopup !== "calendar")
            console.warn("two open:", ShellState.launcherOpen, ShellState.openPopup);
        ShellState.controlCenterOpen = true;
        if (ShellState.calendarOpen || ShellState.openPopup !== "controlCenter")
            console.warn("calendar stayed:", ShellState.openPopup);
        ShellState.controlCenterOpen = false;
        if (ShellState.openPopup !== "")
            console.warn("still open:", ShellState.openPopup);
        ShellState.toggleClipboard();
        root.checked = ShellState.openPopup === "clipboard";
        if (!root.checked)
            console.warn("toggle:", ShellState.openPopup);
    }
}
