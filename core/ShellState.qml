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
    // SxMcellar (Wine): an ordinary window, not a popup, so opening it
    // closes nothing and installers and Wine's own windows sit beside it.
    property bool cellarOpen: false
    property bool calendarOpen: false
    // Notification center: the bar's bell, or resting the pointer on the
    // clock / idle island (it then closes again when the pointer leaves).
    property bool notificationsOpen: false
    readonly property bool notificationsByHover: hoverPopup === "notifications" && notificationsOpen
    // Under which part of the bar it opens: left | center | right.
    property string notificationsSide: "center"
    property bool clipboardOpen: false
    property bool screenshotOpen: false
    property bool wallpaperOpen: false
    property bool powerOpen: false
    property bool updatesOpen: false
    property bool overviewOpen: false
    // Super+/ : the shortcut guide.
    property bool shortcutsOpen: false
    // Alt+Tab. The keys come through switcher(dir) while it is open too.
    property bool switcherOpen: false
    signal switcherStep(int dir)
    // Alt let go (a Hyprland release key): go to the picked window.
    signal switcherCommit
    // The way it was opened: 1 = Alt+Tab, -1 = Alt+Shift+Tab.
    property int switcherFirstDir: 1
    // The welcome screen (first start, or Settings -> About).
    property bool welcomeOpen: false
    // SxMlock is up. Only PAM success (modules/lock) sets it back to false,
    // or the compositor refusing the lock (then session.lockCommand runs).
    property bool locked: false
    // The compositor confirmed the lock (ext-session-lock "locked" event).
    property bool lockSecure: false
    // The shell turned the screens off (Settings -> System -> When idle).
    property bool screensOff: false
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

    function toggleCellar() {
        if (!cellarOpen)
            closeAll();
        cellarOpen = !cellarOpen;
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
        notificationsOpen = next;
    }

    // Popups that open by resting the pointer on something: the clock menu
    // (calendar) from the bar's clock, the notification center from the
    // idle island. Which one the pointer opened, "" for none.
    property string hoverPopup: ""
    property string _hoverWant: ""
    onCalendarOpenChanged: {
        if (calendarOpen)
            _only("calendar");
        else if (hoverPopup === "calendar")
            hoverPopup = "";
    }
    onNotificationsOpenChanged: {
        if (notificationsOpen)
            _only("notifications");
        else if (hoverPopup === "notifications")
            hoverPopup = "";
    }

    function _isOpen(name) {
        return name === "calendar" ? calendarOpen : name === "notifications" ? notificationsOpen : false;
    }
    function _setOpen(name, v) {
        if (name === "calendar")
            calendarOpen = v;
        else if (name === "notifications")
            notificationsOpen = v;
    }

    // The pointer entered (over) or left a trigger. Leaving does not close
    // an open popup: it covers the trigger as soon as it opens, so the
    // trigger always reports a leave. The popup's window decides
    // (hoverInside).
    function hoverTrigger(name, over, side) {
        if (over) {
            if (name === "notifications" && side && !notificationsOpen)
                notificationsSide = side;
            if (hoverPopup === name && _isOpen(name)) {
                _hoverClose.stop();
                return;
            }
            if (!anyOpen()) {
                _hoverWant = name;
                _hoverOpen.restart();
            }
        } else if (_hoverWant === name) {
            _hoverOpen.stop();
            _hoverWant = "";
        }
    }
    // From the popup's window: the pointer is over the popup (or the strip
    // between it and the bar), or it moved somewhere else.
    function hoverInside(name, inside) {
        if (hoverPopup !== name || !_isOpen(name))
            return;
        if (inside)
            _hoverClose.stop();
        else if (!_hoverClose.running)
            _hoverClose.restart();
    }
    // Kept for the island and the notification center.
    function hoverNotifications(over, side) {
        hoverTrigger("notifications", over, side);
    }

    function anyOpen() {
        return launcherOpen || overviewOpen || shortcutsOpen || updatesOpen || powerOpen || wallpaperOpen || screenshotOpen || clipboardOpen || controlCenterOpen || calendarOpen || settingsOpen || notificationsOpen;
    }

    property Timer _hoverOpen: Timer {
        interval: 300
        onTriggered: {
            const name = root._hoverWant;
            root._hoverWant = "";
            if (name === "" || root.anyOpen())
                return;
            root.hoverPopup = name;
            root._setOpen(name, true);
        }
    }
    property Timer _hoverClose: Timer {
        interval: 400
        onTriggered: if (root.hoverPopup !== "") {
            root._setOpen(root.hoverPopup, false);
            root.hoverPopup = "";
        }
    }

    // Per screen, where the top bar's side groups end: { left, right } in
    // the screen's x. The island keeps out of that space.
    property var barReach: ({})
    function setBarReach(screen, left, right) {
        const was = barReach[screen];
        if (was && was.left === left && was.right === right)
            return;
        const next = Object.assign({}, barReach);
        next[screen] = { left: left, right: right };
        barReach = next;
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

    // Alt+Tab opens it on the previous window; pressed again (Alt still
    // held) it moves on. Shift goes back.
    function switcher(dir) {
        if (!switcherOpen) {
            closeAll();
            switcherFirstDir = dir < 0 ? -1 : 1;
            switcherOpen = true;
        } else {
            switcherStep(dir);
        }
    }

    function toggleShortcuts() {
        const next = !shortcutsOpen;
        closeAll();
        shortcutsOpen = next;
    }

    function toggleOverview() {
        const next = !overviewOpen;
        closeAll();
        overviewOpen = next;
    }

    // At most one popup at a time, however it was opened (a toggle, IPC, a
    // property set directly): when one opens, the others close. `openPopup`
    // names the one that is open ("" for none).
    readonly property var popups: ["launcher", "overview", "shortcuts", "switcher", "updates", "power", "wallpaper", "screenshot", "clipboard", "controlCenter", "calendar", "notifications"]
    readonly property string openPopup: launcherOpen ? "launcher" : overviewOpen ? "overview" : shortcutsOpen ? "shortcuts" : switcherOpen ? "switcher" : updatesOpen ? "updates" : powerOpen ? "power" : wallpaperOpen ? "wallpaper" : screenshotOpen ? "screenshot" : clipboardOpen ? "clipboard" : controlCenterOpen ? "controlCenter" : calendarOpen ? "calendar" : notificationsOpen ? "notifications" : ""
    function _only(name) {
        if (hoverPopup !== "" && hoverPopup !== name) {
            hoverPopup = "";
            _hoverClose.stop();
        }
        for (const p of popups)
            if (p !== name && root[p + "Open"])
                root[p + "Open"] = false;
    }
    onLauncherOpenChanged: if (launcherOpen)
        _only("launcher")
    onOverviewOpenChanged: if (overviewOpen)
        _only("overview")
    onShortcutsOpenChanged: if (shortcutsOpen)
        _only("shortcuts")
    onSwitcherOpenChanged: if (switcherOpen)
        _only("switcher")
    onUpdatesOpenChanged: if (updatesOpen)
        _only("updates")
    onPowerOpenChanged: if (powerOpen)
        _only("power")
    onWallpaperOpenChanged: if (wallpaperOpen)
        _only("wallpaper")
    onScreenshotOpenChanged: if (screenshotOpen)
        _only("screenshot")
    onClipboardOpenChanged: if (clipboardOpen)
        _only("clipboard")
    onControlCenterOpenChanged: if (controlCenterOpen)
        _only("controlCenter")

    function closeAll() {
        hoverPopup = "";
        _hoverClose.stop();
        launcherOpen = false;
        overviewOpen = false;
        shortcutsOpen = false;
        switcherOpen = false;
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
