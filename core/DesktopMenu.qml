pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.services

// Right-click on the desktop (modules/background).
Singleton {
    function items() {
        return [
            { label: I18n.t("Change wallpaper"), icon: "wallpaper", action: () => ShellState.toggleWallpaper() },
            { label: I18n.t("Open terminal"), icon: "terminal", action: () => Quickshell.execDetached([Config.launcher.terminal]) },
            { label: I18n.t("Arrange widgets"), icon: "widgets", action: () => Widgets.toggleEditing() },
            { separator: true },
            { label: I18n.t("Displays"), icon: "monitor", action: () => ShellState.openSettings("displays") },
            { label: I18n.t("Appearance"), icon: "palette", action: () => ShellState.openSettings("appearance") },
            { label: I18n.t("Settings"), icon: "tune", action: () => ShellState.openSettings("") },
            { separator: true },
            { label: I18n.t("Lock"), icon: "lock", action: () => Session.lock() }
        ];
    }

    function open(screen, x, y) {
        Menus.show(screen, x, y, items());
    }
}
