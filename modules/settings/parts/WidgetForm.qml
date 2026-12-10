pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../../core/Widgets.js" as W

// Everything that can be set on one widget instance: its card style and
// opacity, its spot (lock screen), and the manifest's settings. The same
// form serves the desktop (Config.widgets.instances) and the lock screen
// (Config.widgets.lock).
Column {
    id: root

    property var instance
    property bool lock: false
    readonly property var entry: Widgets.entry(instance.widget)
    readonly property var style: Widgets.styleOf(instance)
    readonly property var fields: W.formFields(entry?.manifest, lock)
    readonly property var fieldKeys: fields.map(f => f.key)
    readonly property var values: Widgets.settingsOf(instance)

    objectName: "widgetForm"
    width: parent ? parent.width : 0

    // Saves one setting after checking it against the manifest.
    function commit(key, value) {
        const f = fields.find(x => x.key === key);
        if (!f)
            return false;
        const v = W.coerceSetting(f, value);
        if (v === undefined)
            return false;
        if (lock)
            Widgets.setLockSetting(instance.id, key, v);
        else
            Widgets.setSetting(instance.id, key, v);
        return true;
    }
    function setStyle(style, opacity) {
        if (lock)
            Widgets.setLockStyle(instance.id, style, opacity);
        else
            Widgets.setStyle(instance.id, style, opacity);
    }

    SettingRow {
        label: I18n.t("Style")
        description: root.style.style === "glass" ? I18n.t("See-through; blurred where Hyprland blurs sxmshell-widget") : root.style.style === "bare" ? I18n.t("No card, just the widget") : I18n.t("Solid card")
        Choice {
            options: [{ id: "card", label: I18n.t("Card") }, { id: "glass", label: I18n.t("Glass") }, { id: "bare", label: I18n.t("Bare") }]
            value: root.style.style
            onPicked: id => root.setStyle(id, root.style.opacity)
        }
    }
    SettingRow {
        visible: root.style.style !== "bare"
        label: I18n.t("Opacity")
        NumberSlider {
            from: 0.2
            to: 1
            stepSize: 0.05
            value: root.style.opacity
            format: v => Math.round(v * 100) + "%"
            onMoved: root.setStyle(root.style.style, Math.round(value * 100) / 100)
        }
    }

    // The manifest's settings.
    Repeater {
        model: root.fields

        SettingRow {
            id: field
            required property var modelData
            readonly property var value: root.values[modelData.key]
            objectName: "settingField"
            label: I18n.t(modelData.label ?? modelData.key)

            Loader {
                sourceComponent: field.modelData.type === "boolean" ? toggle : field.modelData.type === "enum" ? choice : text
            }
            Component {
                id: toggle
                Switch {
                    checked: !!field.value
                    onClicked: root.commit(field.modelData.key, !field.value)
                }
            }
            Component {
                id: choice
                Choice {
                    options: (field.modelData.options ?? []).map(o => ({ id: String(o), label: I18n.t(String(o)) }))
                    value: String(field.value)
                    onPicked: id => root.commit(field.modelData.key, id)
                }
            }
            Component {
                id: text
                Field {
                    implicitWidth: 220
                    mono: field.modelData.type !== "string"
                    text: String(field.value ?? "")
                    onCommitted: t => {
                        if (!root.commit(field.modelData.key, t))
                            reset();
                    }
                }
            }
        }
    }
}
