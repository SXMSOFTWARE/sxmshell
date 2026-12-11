import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Composition root. Each top-level module is instantiated through SafeModule,
// so one module failing to load (missing optional dependency, syntax error
// in a user edit) never takes down the rest of the shell. Windows that are
// opened now and then (settings, calendar, clipboard, wallpapers, updates,
// overview, welcome) are lazy: built when opened, let go a minute after.
Scope {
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
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/launcher/Launcher.qml")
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
        wanted: ShellState.settingsOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/calendar/Calendar.qml")
        lazy: true
        wanted: ShellState.calendarOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/clipboard/ClipboardHistory.qml")
        lazy: true
        wanted: ShellState.clipboardOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/screenshot/ScreenshotBar.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/screenshot/ScreenshotEditor.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/screenshot/RecordPicker.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/wallpaper/WallpaperPicker.qml")
        lazy: true
        wanted: ShellState.wallpaperOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/polkit/PolkitDialog.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/power/PowerMenu.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/menu/ContextMenu.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/notifcenter/NotificationCenter.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/updates/UpdatesWindow.qml")
        lazy: true
        wanted: ShellState.updatesOpen
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/overview/Overview.qml")
        lazy: true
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
        wanted: ShellState.welcomeOpen || (Config.ready && !Config.firstRun.done)
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/lock/Lock.qml")
    }
    SafeModule {
        source: Qt.resolvedUrl("modules/idle/IdleActions.qml")
        lazy: true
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
    }
}
