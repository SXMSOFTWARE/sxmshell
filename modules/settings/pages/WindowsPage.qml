pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.core
import qs.services
import qs.themes
import qs.modules.settings.parts
import "../../../core/HyprExtras.js" as HX

// Windows: Alt+Tab, hot corners, touchpad gestures and window rules.
ColumnLayout {
    id: root

    spacing: Theme.spacing.xl

    readonly property var cornerActions: ["none", "overview", "launcher", "controlcenter", "notifications", "switcher", "lock", "screenshot", "settings"]
    readonly property var actionNames: ({
            none: "Nothing",
            overview: "Workspace overview",
            launcher: "Launcher",
            controlcenter: "Control center",
            notifications: "Notifications",
            switcher: "Switch windows",
            lock: "Lock",
            screenshot: "Screenshot",
            settings: "Settings",
            workspace: "Switch workspace",
            close: "Close the window",
            fullscreen: "Fullscreen",
            float: "Floating window"
        })
    readonly property var directionNames: ({
            horizontal: "Sideways",
            vertical: "Up or down",
            left: "Left",
            right: "Right",
            up: "Up",
            down: "Down"
        })

    function setGesture(i, key, value) {
        const l = Config.gestures.list.slice();
        const g = Object.assign({}, l[i]);
        g[key] = value;
        if (key === "action" && value === "workspace")
            g.direction = "horizontal";
        l[i] = g;
        Config.gestures.list = l;
    }
    function setRule(i, key, value) {
        const l = Config.windowRules.list.slice();
        const r = Object.assign({}, l[i]);
        r[key] = value;
        if (key === "float" && !value)
            r.pin = false;
        l[i] = r;
        Config.windowRules.list = l;
    }

    Component.onCompleted: HyprExtras.readOpenApps()

    Section {
        title: I18n.t("Switch windows")
        note: I18n.t("Alt + Tab opens it on the previous window; Tab moves on, letting go of Alt goes there, Esc stays. Q closes the picked window.")

        SettingRow {
            label: I18n.t("Alt + Tab")
            Switch {
                objectName: "switcherEnabled"
                checked: Config.switcher.enabled
                onClicked: Config.switcher.enabled = !Config.switcher.enabled
            }
        }
        SettingRow {
            label: I18n.t("Windows from")
            Choice {
                options: [{ id: "all", label: I18n.t("Everywhere") }, { id: "workspace", label: I18n.t("This workspace") }, { id: "monitor", label: I18n.t("This screen") }]
                value: Config.switcher.scope
                onPicked: id => Config.switcher.scope = id
            }
        }
        SettingRow {
            label: I18n.t("Window pictures")
            description: I18n.t("Off: the app's icon only")
            Switch {
                checked: Config.switcher.previews
                onClicked: Config.switcher.previews = !Config.switcher.previews
            }
        }
        SettingRow {
            label: I18n.t("Workspace numbers")
            Switch {
                checked: Config.switcher.showWorkspace
                onClicked: Config.switcher.showWorkspace = !Config.switcher.showWorkspace
            }
        }
    }

    Section {
        title: I18n.t("Hot corners")
        note: I18n.t("Rest the pointer in a corner of the screen. Not while a window is fullscreen.")

        SettingRow {
            label: I18n.t("Hot corners")
            Switch {
                objectName: "hotCornersEnabled"
                checked: Config.hotCorners.enabled
                onClicked: Config.hotCorners.enabled = !Config.hotCorners.enabled
            }
        }
        Repeater {
            model: [{ id: "topLeft", label: "Top left" }, { id: "topRight", label: "Top right" }, { id: "bottomLeft", label: "Bottom left" }, { id: "bottomRight", label: "Bottom right" }]

            SettingRow {
                id: cornerRow
                required property var modelData
                visible: Config.hotCorners.enabled
                label: I18n.t(modelData.label)
                Dropdown {
                    objectName: "corner-" + cornerRow.modelData.id
                    mono: false
                    options: root.cornerActions
                    value: Config.hotCorners[cornerRow.modelData.id]
                    label: v => I18n.t(root.actionNames[v] ?? v)
                    onPicked: v => Config.hotCorners[cornerRow.modelData.id] = v
                }
            }
        }
        SettingRow {
            visible: Config.hotCorners.enabled
            label: I18n.t("Wait")
            NumberSlider {
                from: 0
                to: 1000
                stepSize: 50
                value: Config.hotCorners.delay
                format: v => Math.round(v) + " ms"
                onMoved: Config.hotCorners.delay = Math.round(value)
            }
        }
    }

    Section {
        title: I18n.t("Touchpad gestures")
        note: I18n.t("Given to Hyprland. Needs a Hyprland with gesture support; a notification says so when yours has none.")

        SettingRow {
            label: I18n.t("Gestures")
            Switch {
                objectName: "gesturesEnabled"
                checked: Config.gestures.enabled
                onClicked: Config.gestures.enabled = !Config.gestures.enabled
            }
        }
        Repeater {
            model: Config.gestures.enabled ? Config.gestures.list : []

            RowLayout {
                id: gest
                required property var modelData
                required property int index
                x: Theme.spacing.lg
                width: (parent?.width ?? 0) - Theme.spacing.lg * 2
                height: implicitHeight + Theme.spacing.md
                spacing: Theme.spacing.sm

                Dropdown {
                    Layout.preferredWidth: 90
                    mono: false
                    options: ["3", "4", "5"]
                    value: String(gest.modelData.fingers)
                    label: v => I18n.t("%1 fingers", [v])
                    onPicked: v => root.setGesture(gest.index, "fingers", Number(v))
                }
                Dropdown {
                    Layout.preferredWidth: 130
                    mono: false
                    options: gest.modelData.action === "workspace" ? ["horizontal"] : HX.directions()
                    value: gest.modelData.direction
                    label: v => I18n.t(root.directionNames[v] ?? v)
                    onPicked: v => root.setGesture(gest.index, "direction", v)
                }
                Dropdown {
                    Layout.fillWidth: true
                    mono: false
                    options: HX.gestureActions()
                    value: gest.modelData.action
                    label: v => I18n.t(root.actionNames[v] ?? v)
                    onPicked: v => root.setGesture(gest.index, "action", v)
                }
                IconButton {
                    size: Theme.size.controlSm
                    icon: "delete"
                    tooltip: I18n.t("Remove")
                    onClicked: {
                        const l = Config.gestures.list.slice();
                        l.splice(gest.index, 1);
                        Config.gestures.list = l;
                    }
                }
            }
        }
        SectionActions {
            visible: Config.gestures.enabled
            TextButton {
                text: I18n.t("Add a gesture")
                icon: "add"
                onClicked: Config.gestures.list = Config.gestures.list.concat([{ fingers: 3, direction: "up", action: "overview" }])
            }
        }
    }

    Section {
        title: I18n.t("Window rules")
        note: I18n.t("How an app's windows open: on a workspace, floating, see-through. Given to Hyprland; new windows follow them.")

        Repeater {
            model: Config.windowRules.list

            ColumnLayout {
                id: rule
                objectName: "windowRule"
                required property var modelData
                required property int index
                x: Theme.spacing.lg
                width: (parent?.width ?? 0) - Theme.spacing.lg * 2
                spacing: Theme.spacing.xs

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm
                    Field {
                        Layout.fillWidth: true
                        mono: true
                        placeholder: I18n.t("App id, e.g. firefox")
                        text: rule.modelData.app ?? ""
                        onCommitted: t => root.setRule(rule.index, "app", t.trim())
                    }
                    IconButton {
                        size: Theme.size.controlSm
                        icon: "delete"
                        tooltip: I18n.t("Remove")
                        onClicked: {
                            const l = Config.windowRules.list.slice();
                            l.splice(rule.index, 1);
                            Config.windowRules.list = l;
                        }
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm
                    Dropdown {
                        width: 170
                        mono: false
                        options: ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]
                        value: String(rule.modelData.workspace ?? 0)
                        label: v => v === "0" ? I18n.t("Any workspace") : I18n.t("Workspace %1", [v])
                        onPicked: v => root.setRule(rule.index, "workspace", Number(v))
                    }
                    ToggleChip {
                        inline: true
                        icon: "visibility_off"
                        label: I18n.t("Quietly")
                        tooltip: I18n.t("Open there without going there")
                        active: rule.modelData.silent ?? false
                        visible: (rule.modelData.workspace ?? 0) > 0
                        onToggled: root.setRule(rule.index, "silent", !active)
                    }
                    ToggleChip {
                        inline: true
                        icon: "picture_in_picture"
                        label: I18n.t("Floating")
                        active: rule.modelData.float ?? false
                        onToggled: root.setRule(rule.index, "float", !active)
                    }
                    ToggleChip {
                        inline: true
                        icon: "push_pin"
                        label: I18n.t("Pinned")
                        tooltip: I18n.t("On every workspace (floating windows)")
                        visible: rule.modelData.float ?? false
                        active: rule.modelData.pin ?? false
                        onToggled: root.setRule(rule.index, "pin", !active)
                    }
                    Dropdown {
                        width: 130
                        mono: false
                        options: ["1", "0.95", "0.9", "0.85", "0.8", "0.7"]
                        value: String(rule.modelData.opacity ?? 1)
                        label: v => v === "1" ? I18n.t("Opaque") : Math.round(Number(v) * 100) + "%"
                        onPicked: v => root.setRule(rule.index, "opacity", Number(v))
                    }
                }
                Hairline {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.spacing.xs
                }
            }
        }

        // Add one for an app that is open now, or typed.
        Flow {
            x: Theme.spacing.lg
            width: (parent?.width ?? 0) - Theme.spacing.lg * 2
            spacing: Theme.spacing.sm
            visible: HyprExtras.openApps.length > 0

            StyledText {
                text: I18n.t("Open now:")
                color: Theme.colors.onSurfaceVariant
                height: 32
                verticalAlignment: Text.AlignVCenter
            }
            Repeater {
                model: HyprExtras.openApps.filter(a => !Config.windowRules.list.some(r => r.app === a)).slice(0, 12)
                ToggleChip {
                    required property string modelData
                    objectName: "ruleApp"
                    inline: true
                    icon: "add"
                    label: modelData
                    onToggled: Config.windowRules.list = Config.windowRules.list.concat([{ app: modelData, workspace: 0, silent: false, float: true, pin: false, opacity: 1 }])
                }
            }
        }
        SectionActions {
            TextButton {
                objectName: "addRule"
                text: I18n.t("Add a rule")
                icon: "add"
                onClicked: Config.windowRules.list = Config.windowRules.list.concat([{ app: "", workspace: 0, silent: false, float: true, pin: false, opacity: 1 }])
            }
        }
    }
}
