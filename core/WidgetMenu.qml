pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.services
import "Widgets.js" as W

// Right-click on a desktop widget (modules/widgets/WidgetWindow.qml).
Singleton {
    function items(inst) {
        const e = Widgets.entry(inst.widget);
        const style = W.styleOf(inst);
        const styles = [["card", I18n.t("Card")], ["glass", I18n.t("Glass")], ["bare", I18n.t("Bare")]];
        return [
            { label: I18n.t("Customize…"), icon: "tune", action: () => Widgets.customize(inst.id) },
            { label: I18n.t("Style"), icon: "palette", children: styles.map(s => ({
                    label: s[1],
                    checked: style.style === s[0],
                    action: () => Widgets.setStyle(inst.id, s[0], style.opacity)
                })) },
            { label: I18n.t("Move and resize"), icon: "open_with", action: () => Widgets.arrange(false) },
            { separator: true },
            { label: I18n.t("Bring to front"), icon: "flip_to_front", action: () => Widgets.raise(inst.id) },
            { label: I18n.t("Send to back"), icon: "flip_to_back", action: () => Widgets.lower(inst.id) },
            { label: I18n.t("Duplicate"), icon: "content_copy", action: () => Widgets.duplicate(inst.id) },
            { label: I18n.t("Also on the lock screen"), icon: "lock", enabled: W.lockAllowed(e), action: () => Widgets.toLock(inst.id) },
            { separator: true },
            { label: I18n.t("Remove"), icon: "delete", children: [
                    { label: I18n.t("Remove %1", [e?.manifest?.name ?? inst.widget]), icon: "delete", action: () => Widgets.remove(inst.id) }
                ] },
            { separator: true },
            { label: I18n.t("All widget settings"), icon: "widgets", action: () => ShellState.openSettings("widgets") }
        ];
    }
}
