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
    // Notification center: the bar's bell, or resting the pointer on the
    // clock / idle island (it then closes again when the pointer leaves).
    property bool notificationsOpen: false
    property bool notificationsByHover: false
    // Under which part of the bar it opens: left | center | right.
    property string notificationsSide: "center"
    property bool clipboardOpen: false
    property bool screenshotOpen: false
    property bool wallpaperOpen: false
    property bool powerOpen: false
    property bool updatesOpen: false
    property bool overviewOpen: false
    // SxMlock is up. Only PAM success (modules/lock) sets it back to false,
    // or the compositor refusing the lock (then session.lockCommand runs).
    property bool locked: false
    // The compositor confirmed the lock (ext-session-lock "locked" event).
    property bool lockSecure: false
    // modules/lock loaded; Session.lock() falls back to lockCommand if not.
    property bool lockerReady: false
    // appearance | layout | dock | mascot | notifications | clock | system | keys | about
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

    function toggleNotifications(side) {
        const next = !notificationsOpen;
        if (side)
            notificationsSide = side;
        closeAll();
        notificationsByHover = false;
        notificationsOpen = next;
    }

    // Pointer over a trigger (clock, idle island) or the open panel.
    function hoverNotifications(over, side) {
        if (over) {
            if (side && !notificationsOpen)
                notificationsSide = side;
            _hoverClose.stop();
            if (!notificationsOpen && !_hoverOpen.running && !anyOpen())
                _hoverOpen.start();
        } else {
            _hoverOpen.stop();
            if (notificationsOpen && notificationsByHover)
                _hoverClose.restart();
        }
    }

    function anyOpen() {
        return launcherOpen || overviewOpen || updatesOpen || powerOpen || wallpaperOpen || screenshotOpen || clipboardOpen || controlCenterOpen || calendarOpen || settingsOpen || notificationsOpen;
    }

    property Timer _hoverOpen: Timer {
        interval: 300
        onTriggered: {
            if (root.anyOpen())
                return;
            root.notificationsByHover = true;
            root.notificationsOpen = true;
        }
    }
    property Timer _hoverClose: Timer {
        interval: 450
        onTriggered: if (root.notificationsByHover)
            root.notificationsOpen = false
    }

    function toggleCalendar() {
        const next = !calendarOpen;
        closeAll();
        calendarOpen = next;
    }

    function toggleClipboard() {
        const next = !clipboardOpen;
        closeAll();
        clipboardOpen = next;
    }

    function toggleScreenshot() {
        const next = !screenshotOpen;
        closeAll();
        screenshotOpen = next;
    }

    function toggleWallpaper() {
        const next = !wallpaperOpen;
        closeAll();
        wallpaperOpen = next;
    }

    function togglePower() {
        const next = !powerOpen;
        closeAll();
        powerOpen = next;
    }

    function toggleUpdates() {
        const next = !updatesOpen;
        closeAll();
        updatesOpen = next;
    }

    function toggleOverview() {
        const next = !overviewOpen;
        closeAll();
        overviewOpen = next;
    }

    function closeAll() {
        launcherOpen = false;
        overviewOpen = false;
        updatesOpen = false;
        powerOpen = false;
        wallpaperOpen = false;
        screenshotOpen = false;
        clipboardOpen = false;
        controlCenterOpen = false;
        calendarOpen = false;
        notificationsOpen = false;
    }
}
