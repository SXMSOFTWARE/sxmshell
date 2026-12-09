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
    property bool settingsOpen: false
    property bool calendarOpen: false
    // SxMlock is up. Only PAM success (modules/lock) sets it back to false.
    property bool locked: false
    // appearance | layout | bar | dock | mascot | notifications | system | about
    property string settingsPage: "appearance"

    function openSettings(page) {
        closeAll();
        if (page)
            settingsPage = page;
        settingsOpen = true;
    }

    function toggleSettings() {
        if (settingsOpen)
            settingsOpen = false;
        else
            openSettings("");
    }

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

    function toggleCalendar() {
        const next = !calendarOpen;
        closeAll();
        calendarOpen = next;
    }

    function closeAll() {
        launcherOpen = false;
        controlCenterOpen = false;
        calendarOpen = false;
    }
}
