import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.integrations
import qs.services

// External control.
//
// From a terminal or keybind:
//   qs -c sxmshell ipc call launcher toggle
//   qs -c sxmshell ipc call controlcenter toggle
//   qs -c sxmshell ipc call theme preset ocean
//
// Hyprland global shortcuts (no process spawn, recommended):
//   bind = SUPER, SPACE, global, sxmshell:launcher
//   bind = SUPER, A,     global, sxmshell:controlcenter
//   bind = SUPER, COMMA, global, sxmshell:settings
//   bind = SUPER, L,     global, sxmshell:lock
//   bind = SUPER, V,     global, sxmshell:clipboard
//   bind = SUPER SHIFT, S, global, sxmshell:screenshot
//   bind = SUPER, W,     global, sxmshell:wallpaper
//   bind = SUPER, ESCAPE, global, sxmshell:power
//   bind = SUPER, TAB,   global, sxmshell:overview
Scope {
    IpcHandler {
        target: "launcher"

        function toggle(): void {
            ShellState.toggleLauncher();
        }
        function open(): void {
            if (!ShellState.launcherOpen)
                ShellState.toggleLauncher();
        }
        function close(): void {
            ShellState.launcherOpen = false;
        }
    }

    IpcHandler {
        target: "controlcenter"

        function toggle(): void {
            ShellState.toggleControlCenter();
        }
        function page(name: string): void {
            ShellState.toggleControlCenter(name);
        }
        function close(): void {
            ShellState.controlCenterOpen = false;
        }
    }

    IpcHandler {
        target: "settings"

        function toggle(): void {
            ShellState.toggleSettings();
        }
        function open(page: string): void {
            ShellState.openSettings(page);
        }
        function close(): void {
            ShellState.settingsOpen = false;
        }
    }

    // SxMcellar: `ipc call cellar run fl-studio fl64-1a2b3c4d` starts a
    // program the way its launcher entry does, without the window.
    IpcHandler {
        target: "cellar"

        function toggle(): void {
            ShellState.toggleCellar();
        }
        function open(cellar: string): void {
            ShellState.cellarOpen = true;
            if (cellar !== "")
                Cellar.select(cellar);
        }
        function close(): void {
            ShellState.cellarOpen = false;
        }
        function run(cellar: string, program: string): void {
            Cellar.current = cellar;
            Cellar.run(program, "");
        }
    }

    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            ShellState.toggleClipboard();
        }
        function close(): void {
            ShellState.clipboardOpen = false;
        }
    }

    IpcHandler {
        target: "screenshot"

        function open(): void {
            ShellState.toggleScreenshot();
        }
        // Freeze the screen, pick a region and draw on it.
        function edit(): void {
            Screenshot.edit();
        }
        // region | window | screen
        function capture(mode: string): void {
            Screenshot.capture(mode);
        }
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            ShellState.toggleWallpaper();
        }
        function set(path: string): void {
            Wallpaper.set(path, "");
        }
        function current(): string {
            return Wallpaper.current;
        }
    }

    IpcHandler {
        target: "updates"

        function toggle(): void {
            ShellState.toggleUpdates();
        }
        function check(): void {
            Updates.check();
        }
    }

    IpcHandler {
        target: "shortcuts"

        function toggle(): void {
            ShellState.toggleShortcuts();
        }
    }

    IpcHandler {
        target: "overview"

        function toggle(): void {
            ShellState.toggleOverview();
        }
    }

    IpcHandler {
        target: "workspaces"

        // The first unused workspace (no limit unless workspaces.limit is set).
        function create(): void {
            Compositor.newWorkspace();
        }
    }

    IpcHandler {
        target: "power"

        function toggle(): void {
            ShellState.togglePower();
        }
    }

    // Locking only; there is deliberately no unlock call.
    IpcHandler {
        target: "lock"

        function lock(): void {
            Session.lock();
        }
        function isLocked(): bool {
            return ShellState.locked;
        }
    }

    IpcHandler {
        target: "theme"

        function preset(id: string): void {
            Config.theme.preset = id;
        }
        function mode(m: string): void {
            Config.theme.mode = m;
        }
        function toggleMode(): void {
            Config.theme.mode = Config.theme.mode === "light" ? "dark" : "light";
        }
    }

    IpcHandler {
        target: "widgets"

        function arrange(): void {
            Widgets.toggleEditing();
        }
        function reload(): void {
            Widgets.refresh();
        }
    }

    IpcHandler {
        target: "focus"

        function toggle(): void {
            Focus.toggle();
        }
        function start(minutes: int): void {
            Focus.start(minutes);
        }
        function stop(): void {
            Focus.stop();
        }
    }

    IpcHandler {
        target: "notifications"

        function toggleDnd(): void {
            Config.notifications.dnd = !Config.notifications.dnd;
        }
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "launcher"
        description: "Toggle the SxMlauncher"
        onPressed: ShellState.toggleLauncher()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "controlcenter"
        description: "Toggle the SxMcenter"
        onPressed: ShellState.toggleControlCenter()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "shortcuts"
        description: "Show the keyboard shortcuts"
        onPressed: ShellState.toggleShortcuts()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "processes"
        description: "Show the busiest processes"
        onPressed: ShellState.toggleControlCenter("processes")
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "dnd"
        description: "Toggle Do Not Disturb"
        onPressed: Config.notifications.dnd = !Config.notifications.dnd
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "cellar"
        description: "Open SxMcellar (Windows programs with Wine)"
        onPressed: ShellState.toggleCellar()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "focus"
        description: "Start or end a focus session"
        onPressed: Focus.toggle()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "settings"
        description: "Open SxMshell settings"
        onPressed: ShellState.toggleSettings()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "clipboard"
        description: "Clipboard history"
        onPressed: ShellState.toggleClipboard()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "screenshot"
        description: "Screenshot: pick a region and draw on it"
        onPressed: Screenshot.edit()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "screenshot-bar"
        description: "Screenshot: choose region, window or screen"
        onPressed: ShellState.toggleScreenshot()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "workspace-new"
        description: "Open the first unused workspace"
        onPressed: Compositor.newWorkspace()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "screenshot-region"
        description: "Screenshot of a region"
        onPressed: Screenshot.capture("region")
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "screenshot-screen"
        description: "Screenshot of the focused screen"
        onPressed: Screenshot.capture("screen")
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "wallpaper"
        description: "Wallpaper picker"
        onPressed: ShellState.toggleWallpaper()
    }

    IpcHandler {
        target: "switcher"

        function next(): void {
            ShellState.switcher(1);
        }
        function previous(): void {
            ShellState.switcher(-1);
        }
        function commit(): void {
            if (ShellState.switcherOpen)
                ShellState.switcherCommit();
        }
        function close(): void {
            ShellState.switcherOpen = false;
        }
    }

    // Screen magnifier (Settings -> Accessibility).
    IpcHandler {
        target: "zoom"

        function zoomIn(): void {
            HyprExtras.zoomIn();
        }
        function zoomOut(): void {
            HyprExtras.zoomOut();
        }
        function reset(): void {
            HyprExtras.zoomReset();
        }
    }

    // qs -c sxmshell ipc call timer start 10m   (also 90s, 1h30, 5:00)
    IpcHandler {
        target: "timer"

        function start(duration: string): void {
            Countdown.startText(duration);
        }
        function pomodoro(): void {
            Countdown.pomodoro();
        }
        function pause(): void {
            Countdown.togglePause();
        }
        function stop(): void {
            Countdown.stop();
        }
    }

    IpcHandler {
        target: "phone"

        function ring(): void {
            Phone.ring();
        }
        function send(text: string): void {
            Phone.sendText(text);
        }
    }

    IpcHandler {
        target: "welcome"

        function open(): void {
            ShellState.closeAll();
            ShellState.welcomeOpen = true;
        }
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "switcher"
        description: "Switch windows"
        onPressed: ShellState.switcher(1)
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "switcher-back"
        description: "Switch windows (backwards)"
        onPressed: ShellState.switcher(-1)
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "switcher-commit"
        description: "Go to the window picked in the switcher"
        onPressed: if (ShellState.switcherOpen)
            ShellState.switcherCommit()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "zoom-in"
        description: "Magnifier: zoom in"
        onPressed: HyprExtras.zoomIn()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "zoom-out"
        description: "Magnifier: zoom out"
        onPressed: HyprExtras.zoomOut()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "overview"
        description: "Workspace overview"
        onPressed: ShellState.toggleOverview()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "power"
        description: "Power menu"
        onPressed: ShellState.togglePower()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "lock"
        description: "Lock the session with SxMlock"
        onPressed: Session.lock()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "record"
        description: "Record the screen (again to stop)"
        onPressed: Recorder.toggle("region")
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "colorpicker"
        description: "Pick a colour"
        onPressed: ColorPicker.pick()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "ocr"
        description: "Copy text from the screen"
        onPressed: Ocr.read()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "caffeine"
        description: "Stay awake"
        onPressed: Caffeine.toggle()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "gamemode"
        description: "Game mode"
        onPressed: GameMode.toggle()
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "keyboard-next"
        description: "Next keyboard layout"
        onPressed: Keyboard.next()
    }

    IpcHandler {
        target: "record"

        // A region (picked), the focused screen, or stop.
        function toggle(): void {
            Recorder.toggle("region");
        }
        function region(): void {
            Recorder.start("region");
        }
        function screen(): void {
            Recorder.start("screen");
        }
        function stop(): void {
            Recorder.stop();
        }
    }

    IpcHandler {
        target: "tools"

        function colorpicker(): void {
            ColorPicker.pick();
        }
        function ocr(): void {
            Ocr.read();
        }
        function caffeine(): void {
            Caffeine.toggle();
        }
        function gamemode(): void {
            GameMode.toggle();
        }
        function keyboard(): void {
            Keyboard.next();
        }
        // game | work | present | none
        function profile(name: string): void {
            Profiles.set(name === "none" ? Profiles.active : name);
        }
        function vpn(): void {
            ShellState.closeAll();
            ShellState.controlCenterPage = "vpn";
            ShellState.controlCenterOpen = true;
        }
    }
}
