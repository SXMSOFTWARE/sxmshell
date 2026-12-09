import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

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
        name: "dnd"
        description: "Toggle Do Not Disturb"
        onPressed: Config.notifications.dnd = !Config.notifications.dnd
    }

    GlobalShortcut {
        appid: "sxmshell"
        name: "settings"
        description: "Open SxMshell settings"
        onPressed: ShellState.toggleSettings()
    }
}
