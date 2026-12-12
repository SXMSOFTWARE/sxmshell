import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services
import qs.themes

// Composition root. Each top-level module is instantiated through SafeModule,
// so one module failing to load (missing optional dependency, syntax error
// in a user edit) never takes down the rest of the shell. Windows that are
// opened now and then (settings, calendar, clipboard, wallpapers, updates,
// overview, welcome) are lazy: built when opened, let go a while after
// (Settings -> System -> Performance and memory). The power menu, the
// notification center and the screenshot editor are built ahead only in
// the fast profile; the launcher and the control center in all but the
// lowest. Free memory lets go of every closed one at once.
Scope {
    // Running from the start, so a settings file put right is told at once.
    readonly property var health: Health

    // Endless animations rest while away or in a game.
    Binding {
        target: Theme
        property: "paused"
        value: Performance.sleeping || GameMode.active
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/background/Background.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/frame/FrameModule.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/widgets/WidgetHost.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/bar/BarModule.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/island/IslandModule.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/osd/StandaloneOsd.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/dock/DockModule.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/controlcenter/ControlCenter.qml")
        lazy: !Performance.preload
        wanted: ShellState.controlCenterOpen
        keepMs: Performance.keepMs
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/launcher/Launcher.qml")
        lazy: !Performance.preload
        wanted: ShellState.launcherOpen
        keepMs: Performance.keepMs
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/notifications/NotificationPopups.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/mascot/MascotModule.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/settings/Settings.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: ShellState.settingsOpen
    }
    // SxMcellar (Wine): a normal window, built when opened.
    SafeModule {
        source: Qt.resolvedUrl("modules/cellar/CellarWindow.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: ShellState.cellarOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/calendar/Calendar.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: ShellState.calendarOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/clipboard/ClipboardHistory.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: ShellState.clipboardOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/screenshot/ScreenshotBar.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/screenshot/ScreenshotEditor.qml")
        lazy: !Performance.preloadRare
        wanted: Screenshot.editing
        keepMs: Performance.keepMs
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/screenshot/RecordPicker.qml")
        lazy: !Performance.preloadRare
        wanted: Recorder.choosing
        keepMs: Performance.keepMs
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/wallpaper/WallpaperPicker.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: ShellState.wallpaperOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/polkit/PolkitDialog.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/power/PowerMenu.qml")
        lazy: !Performance.preloadRare
        wanted: ShellState.powerOpen
        keepMs: Performance.keepMs
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/menu/ContextMenu.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/notifcenter/NotificationCenter.qml")
        lazy: !Performance.preloadRare
        wanted: ShellState.notificationsOpen
        keepMs: Performance.keepMs
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/updates/UpdatesWindow.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: ShellState.updatesOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/shortcuts/ShortcutGuide.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: ShellState.shortcutsOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/overview/Overview.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: ShellState.overviewOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/switcher/Switcher.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/hotcorners/HotCorners.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/welcome/Welcome.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: ShellState.welcomeOpen || (Config.ready && !Config.firstRun.done)
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/lock/Lock.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/idle/IdleActions.qml")
        lazy: true
        keepMs: Performance.keepMs
        wanted: Config.idle.enabled
    }

    Ipc {}
    CompositorSync {}

    // Disks marked "at login" in Settings -> Disks get mounted.
    Component.onCompleted: {
        Disks.refresh();
        Shortcuts.start();
        Cursors.start();
        Sounds.start();
        // Always on, whatever the bar shows: low battery, staying awake
        // for fullscreen, game mode for running games, the profile, the
        // automatic dark/light mode, quiet hours, the keyboard layout.
        BatteryGuard.check();
        Caffeine.manual = false;
        GameMode.manual = false;
        Profiles.start();
        AutoMode.start();
        QuietHours.check();
        Keyboard.refresh();
        Session.start();
        // The remembered live wallpaper plays again (once settings and
        // screens are there).
        LiveWallpaper.start();
        // Gestures, window rules and the magnifier in Hyprland; the
        // graphics driver check; the phone; the shell's own updates.
        HyprExtras.start();
        GpuDriver.check();
        Phone.refresh();
        ShellUpdate.start();
        // A copy of config.json once a day (Settings -> About -> Backups).
        ConfigBackups.start();
    }
}
