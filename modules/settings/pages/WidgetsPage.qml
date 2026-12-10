pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.core
import qs.integrations
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts

// SxMwidgets: what is on the desktop (with each instance's settings) and
// the catalog. A third-party widget is reviewed and allowed here before
// any of its code runs; the allowance is for this version and these
// permissions only.
ColumnLayout {
    id: page

    spacing: Theme.spacing.xl

    // Instance or catalog id whose details are open; armed = asked once.
    property string open: ""
    property string armed: ""
    readonly property var slotNames: ({
            "top-left": I18n.t("top left"),
            "top-right": I18n.t("top right"),
            "left": I18n.t("left"),
            "right": I18n.t("right"),
            "bottom-left": I18n.t("bottom left"),
            "bottom-right": I18n.t("bottom right")
        })

    readonly property var permissionText: ({
            "network": I18n.t("Talk to the internet"),
            "exec": I18n.t("Run programs"),
            "filesystem-read": I18n.t("Read your files"),
            "filesystem-write": I18n.t("Change your files"),
            "notifications": I18n.t("Show notifications"),
            "media-control": I18n.t("Control media players")
        })

    Component.onCompleted: Widgets.refresh()

    function screenName() {
        return (Compositor.focusedScreen ?? Compositor.primaryScreen)?.name ?? "";
    }

    Section {
        title: I18n.t("On the desktop")
        note: Widgets.instances.length === 0 ? I18n.t("Nothing yet. Add one from the list below.") : ""

        SettingRow {
            label: I18n.t("Show widgets")
            description: I18n.t("Widgets sit under your windows, above the wallpaper")
            Row {
                spacing: Theme.spacing.sm
                TextButton {
                    text: I18n.t("Arrange")
                    onClicked: {
                        ShellState.settingsOpen = false;
                        Widgets.arrange(false);
                    }
                }
                Switch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Config.widgets.enabled
                    onClicked: Config.widgets.enabled = !Config.widgets.enabled
                }
            }
        }

        Repeater {
            model: Widgets.instances

            Column {
                id: inst
                required property var modelData
                readonly property var entry: Widgets.entry(modelData.widget)
                readonly property bool expanded: page.open === modelData.id
                width: parent.width

                SettingRow {
                    label: inst.entry?.manifest?.name ?? inst.modelData.widget
                    description: inst.modelData.screen + "  ·  " + inst.modelData.width + "×" + inst.modelData.height + (Widgets.mayRun(inst.entry) ? "" : "  ·  " + I18n.t("not allowed yet"))
                    Row {
                        spacing: Theme.spacing.sm
                        TextButton {
                            text: inst.expanded ? I18n.t("Close") : I18n.t("Settings")
                            onClicked: page.open = inst.expanded ? "" : inst.modelData.id
                        }
                        TextButton {
                            text: page.armed === inst.modelData.id ? I18n.t("Again to remove") : I18n.t("Remove")
                            onClicked: {
                                if (page.armed === inst.modelData.id)
                                    Widgets.remove(inst.modelData.id);
                                else
                                    page.armed = inst.modelData.id;
                            }
                        }
                    }
                }

                WidgetForm {
                    visible: inst.expanded
                    instance: inst.modelData
                }
            }
        }
    }

    Section {
        title: I18n.t("Lock screen")
        note: I18n.t("Built-in widgets only: nothing third-party runs while the screen is locked. Notes are read-only there.")


        Repeater {
            model: Widgets.lockInstances

            Column {
                id: lockItem
                required property var modelData
                readonly property var entry: Widgets.entry(modelData.widget)
                readonly property bool expanded: page.open === modelData.id
                width: parent.width

                SettingRow {
                    objectName: "lockRow"
                    label: lockItem.entry?.manifest?.name ?? lockItem.modelData.widget
                    description: Widgets.lockAllowed(lockItem.entry) ? "" : I18n.t("Not shown: only built-in widgets made for the lock screen")

                    Row {
                        spacing: Theme.spacing.sm
                        Dropdown {
                            width: 150
                            mono: false
                            options: ["top-left", "top-right", "left", "right", "bottom-left", "bottom-right"]
                            value: lockItem.modelData.slot
                            label: v => page.slotNames[v] ?? v
                            onPicked: v => Widgets.setLockSlot(lockItem.modelData.id, v)
                        }
                        TextButton {
                            text: lockItem.expanded ? I18n.t("Close") : I18n.t("Settings")
                            onClicked: page.open = lockItem.expanded ? "" : lockItem.modelData.id
                        }
                        TextButton {
                            text: page.armed === lockItem.modelData.id ? I18n.t("Again to remove") : I18n.t("Remove")
                            onClicked: {
                                if (page.armed === lockItem.modelData.id)
                                    Widgets.removeLock(lockItem.modelData.id);
                                else
                                    page.armed = lockItem.modelData.id;
                            }
                        }
                    }
                }

                WidgetForm {
                    visible: lockItem.expanded
                    instance: lockItem.modelData
                    lock: true
                }
            }
        }

        SettingRow {
            label: I18n.t("Add to the lock screen")
            Dropdown {
                width: 220
                mono: false
                options: Widgets.lockCatalog.map(e => e.id)
                value: ""
                label: v => v === "" ? I18n.t("Choose a widget") : (Widgets.entry(v)?.manifest?.name ?? v)
                onPicked: v => Widgets.addLock(v, "right")
            }
        }
    }

    Section {
        title: I18n.t("Get widgets")
        note: Widgets.installError !== "" ? Widgets.installError : I18n.t("A git repository with one widget, or one folder per widget. It is copied to %1; nothing in it runs until you review and allow it below.", [Widgets.userDir.replace(Paths.home, "~")])

        SettingRow {
            label: I18n.t("Repository")
            description: Widgets.installStatus !== "" ? Widgets.installStatus : I18n.t("https://… or owner/repo on GitHub")
            Row {
                spacing: Theme.spacing.sm
                Field {
                    id: source
                    objectName: "widgetSource"
                    width: 260
                    mono: true
                    placeholder: "owner/repo"
                    onCommitted: t => Widgets.install(t)
                }
                TextButton {
                    primary: true
                    busy: Widgets.installing
                    text: I18n.t("Install")
                    onClicked: Widgets.install(source.value)
                }
            }
        }
    }

    Section {
        title: I18n.t("Available")
        note: I18n.t("Third-party widgets go in %1, one folder each. They run inside the shell with its rights, so only allow code you trust.", [Widgets.userDir.replace(Paths.home, "~")])

        // The built-ins as one row: they are added from arrange mode's
        // side panel by dragging.
        SettingRow {
            objectName: "defaultsRow"
            label: I18n.t("SxMshell Defaults")
            description: Widgets.catalog.filter(e => e.builtIn).map(e => e.manifest?.name ?? e.id).join(", ")
            TextButton {
                objectName: "defaultsAdd"
                primary: true
                text: I18n.t("Add on the desktop")
                onClicked: {
                    ShellState.settingsOpen = false;
                    Widgets.arrange(true);
                }
            }
        }

        Repeater {
            model: Widgets.catalog.filter(e => !e.builtIn)

            Column {
                id: item
                required property var modelData
                readonly property var m: modelData.manifest ?? ({})
                readonly property bool broken: modelData.errors.length > 0
                readonly property bool allowed: Widgets.mayRun(modelData)
                readonly property bool reviewing: page.open === "review:" + modelData.dir
                width: parent.width

                SettingRow {
                    objectName: "catalogRow"
                    label: (item.m.name ?? item.modelData.dir.split("/").pop()) + (item.m.version ? "  " + item.m.version : "")
                    description: item.broken ? I18n.t("Cannot be used: %1", [item.modelData.errors.join("; ")]) : (item.m.description ?? "") + (item.modelData.builtIn ? "" : "  ·  " + (item.allowed ? I18n.t("allowed") : I18n.t("third-party, not allowed")))
                    Row {
                        spacing: Theme.spacing.sm
                        visible: !item.broken
                        TextButton {
                            visible: !item.modelData.builtIn
                            text: item.reviewing ? I18n.t("Close") : I18n.t("Review")
                            onClicked: page.open = item.reviewing ? "" : "review:" + item.modelData.dir
                        }
                        TextButton {
                            visible: !item.modelData.builtIn && (Config.widgets.sources ?? {})[item.modelData.id] !== undefined
                            text: I18n.t("Update")
                            onClicked: Widgets.update(item.modelData.id)
                        }
                        TextButton {
                            visible: !item.modelData.builtIn && item.modelData.id !== undefined
                            primary: page.armed === "rm:" + item.modelData.id
                            text: page.armed === "rm:" + item.modelData.id ? I18n.t("Again to delete") : I18n.t("Delete")
                            onClicked: {
                                if (page.armed === "rm:" + item.modelData.id) {
                                    Widgets.uninstall(item.modelData.id);
                                    page.armed = "";
                                } else {
                                    page.armed = "rm:" + item.modelData.id;
                                }
                            }
                        }
                        TextButton {
                            visible: item.allowed
                            primary: true
                            text: I18n.t("Add")
                            onClicked: Widgets.add(item.modelData.id, page.screenName())
                        }
                    }
                }

                // Review: what it is, where it lives, what it may do.
                Rectangle {
                    visible: item.reviewing
                    width: parent.width
                    height: review.implicitHeight + 2 * Theme.spacing.lg
                    color: Theme.colors.surfaceContainerLow

                    Column {
                        id: review
                        x: Theme.spacing.lg
                        y: Theme.spacing.lg
                        width: parent.width - 2 * Theme.spacing.lg
                        spacing: Theme.spacing.sm

                        Repeater {
                            model: [
                                [I18n.t("Id"), item.m.id ?? ""],
                                [I18n.t("By"), (item.m.authors ?? []).join(", ") || "—"],
                                [I18n.t("Folder"), item.modelData.dir.replace(Paths.home, "~")],
                                [I18n.t("Runs"), item.m.entry ?? ""],
                                [I18n.t("Needs"), ((item.m.dependencies?.commands ?? []).concat(item.m.dependencies?.qmlModules ?? [])).join(", ") || "—"]
                            ]
                            Row {
                                id: line
                                required property var modelData
                                spacing: Theme.spacing.md
                                StyledText {
                                    width: 72
                                    text: line.modelData[0]
                                    font.pixelSize: Theme.font.small
                                    color: Theme.colors.onSurfaceVariant
                                }
                                StyledText {
                                    text: line.modelData[1]
                                    font.family: Theme.font.mono
                                    font.pixelSize: Theme.font.small
                                    color: Theme.colors.onSurface
                                }
                            }
                        }

                        StyledText {
                            width: parent.width
                            topPadding: Theme.spacing.xs
                            wrapMode: Text.Wrap
                            text: (item.m.permissions ?? []).length === 0 ? I18n.t("It asks for no permissions.") : I18n.t("It asks to: %1", [(item.m.permissions ?? []).map(p => page.permissionText[p] ?? p).join(", ")])
                            font.pixelSize: Theme.font.small
                            color: (item.m.permissions ?? []).length ? Theme.colors.accent : Theme.colors.onSurfaceVariant
                        }

                        Row {
                            spacing: Theme.spacing.sm
                            TextButton {
                                visible: !item.allowed
                                primary: page.armed === item.modelData.id
                                text: page.armed === item.modelData.id ? I18n.t("Again to allow") : I18n.t("Allow this version")
                                onClicked: {
                                    if (page.armed === item.modelData.id) {
                                        Widgets.approve(item.modelData.id);
                                        page.armed = "";
                                    } else {
                                        page.armed = item.modelData.id;
                                    }
                                }
                            }
                            TextButton {
                                visible: item.allowed
                                text: I18n.t("Take back")
                                onClicked: Widgets.revoke(item.modelData.id)
                            }
                        }
                    }
                }
            }
        }

        SettingRow {
            label: I18n.t("Look for new widgets")
            TextButton {
                text: I18n.t("Reload")
                onClicked: Widgets.refresh()
            }
        }
    }
}
