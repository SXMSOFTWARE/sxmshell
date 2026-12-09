pragma Singleton

import QtQuick
import Quickshell

// Runtime UI state shared between modules (which popup is open, etc.).
// Not persisted; persistent settings live in Config, history in AppState.
Singleton {
    id: root

    property bool launcherOpen: false
    property bool controlCenterOpen: false
    // main | network | bluetooth | audio | power
    property string controlCenterPage: "main"

    function toggleLauncher() {
        const next = !launcherOpen;
        closeAll();
        launcherOpen = next;
    }

    function toggleControlCenter(page) {
        const target = page || "main";
        if (controlCenterOpen && (page === undefined || controlCenterPage === target)) {
            controlCenterOpen = false;
            return;
        }
        closeAll();
        controlCenterPage = target;
        controlCenterOpen = true;
    }

    function closeAll() {
        launcherOpen = false;
        controlCenterOpen = false;
    }
}
