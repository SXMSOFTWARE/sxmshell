pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts
import "../../../core/Displays.js" as D
import qs.core

// Monitors on Hyprland. Drag screens on the map to arrange them, pick the
// primary one. Apply tries a change for 15 s; with a classic config Keep holds
// it until Hyprland reloads and Save writes a file hyprland.conf can source,
// with a Lua config it is written to sxmshell-monitors.lua right away.
ColumnLayout {
    id: page

    spacing: Theme.spacing.xl

    readonly property string sourceLine: "source = ~/.config/hypr/sxmshell-monitors.conf"
    // The screen being dragged on the map, "" when none.
    property string dragging: ""
    readonly property var rotations: [{ id: "0", label: I18n.t("0°") }, { id: "1", label: I18n.t("90°") }, { id: "2", label: I18n.t("180°") }, { id: "3", label: I18n.t("270°") }]

    Component.onCompleted: {
        if (!Displays.confirming)
            Displays.refresh();
        Brightness.refreshMonitors();
    }

    function scaleLabel(s) {
        return (Math.round(s * 100) / 100).toString() + "×";
    }

    // The firmware's framebuffer instead of the graphics driver.
    Rectangle {
        objectName: "noDriverWarning"
        visible: Displays.noDriver
        Layout.fillWidth: true
        implicitHeight: warnCol.implicitHeight + 2 * Theme.spacing.lg
        radius: Theme.shape.large
        color: Theme.alpha(Theme.colors.error, 0.12)
        border.width: 1
        border.color: Theme.alpha(Theme.colors.error, 0.4)

        ColumnLayout {
            id: warnCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.xs

            StyledText {
                Layout.fillWidth: true
                text: I18n.t("The graphics card's driver did not load")
                font.weight: Font.DemiBold
                color: Theme.colors.error
            }
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: I18n.t("The screen is \"Unknown\", has one low resolution and other screens are missing: the system's basic picture driver runs instead of the card's. This is not a setting; after a kernel or driver update the driver often does not match the kernel. Nothing is applied here until it is fixed, so your screens' settings stay. Check with: lspci -k | grep -A3 VGA")
                color: Theme.colors.onSurfaceVariant
            }
            TextButton {
                objectName: "noDriverWhy"
                Layout.topMargin: Theme.spacing.xs
                text: I18n.t("Why, and what to do")
                icon: "arrow_forward"
                onClicked: ShellState.settingsPage = "system"
            }
        }
    }

    // Arrangement: each screen at its logical size and position.
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 168
        radius: Theme.shape.large
        color: Theme.colors.surfaceContainerLow
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.06)

        Item {
            id: map
            anchors.centerIn: parent
            readonly property var boxes: D.arrangement(Displays.monitors, parent.width - 64, parent.height - 40)
            width: boxes.length ? Math.max(...boxes.map(b => b.x + b.w)) : 0
            height: boxes.length ? Math.max(...boxes.map(b => b.y + b.h)) : 0

            Repeater {
                model: map.boxes

                Rectangle {
                    id: box
                    required property var modelData
                    readonly property var monitor: Displays.monitors.find(m => m.name === modelData.name)
                    readonly property bool isPrimary: Displays.primary === modelData.name
                    // Map pixels per logical pixel.
                    readonly property real k: monitor ? modelData.w / Math.max(1, D.logicalSize(monitor).w) : 1
                    x: modelData.x + 2
                    y: modelData.y + 2
                    z: drag.drag.active ? 2 : 1
                    width: modelData.w - 4
                    height: modelData.h - 4
                    radius: Theme.shape.small
                    color: drag.drag.active ? Theme.colors.primaryContainer : Theme.colors.surfaceContainerHighest
                    border.width: isPrimary ? 2 : 1
                    border.color: isPrimary ? Theme.colors.primary : Theme.alpha(Theme.colors.onSurface, 0.14)

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 8
                        spacing: 2
                        StyledText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: box.modelData.name
                            font.family: Theme.font.mono
                            font.pixelSize: Theme.font.small
                            color: drag.drag.active ? Theme.colors.onPrimaryContainer : Theme.colors.onSurfaceVariant
                        }
                        StyledText {
                            width: parent.width
                            visible: box.isPrimary
                            horizontalAlignment: Text.AlignHCenter
                            text: I18n.t("Primary")
                            font.pixelSize: Theme.font.small
                            color: Theme.colors.primary
                        }
                    }

                    // Drag to move the screen; it snaps against its neighbour
                    // when dropped. A click makes it the primary screen.
                    MouseArea {
                        id: drag
                        anchors.fill: parent
                        cursorShape: drag.drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        drag.target: Displays.confirming ? null : box
                        drag.threshold: 4
                        onPressed: page.dragging = box.modelData.name
                        onReleased: {
                            page.dragging = "";
                            if (!box.monitor || Displays.confirming)
                                return;
                            const moved = Math.abs(box.x - (box.modelData.x + 2)) + Math.abs(box.y - (box.modelData.y + 2));
                            if (moved < 4) {
                                box.x = Qt.binding(() => box.modelData.x + 2);
                                box.y = Qt.binding(() => box.modelData.y + 2);
                                Displays.setPrimary(box.modelData.name);
                                return;
                            }
                            const lx = box.monitor.x + (box.x - (box.modelData.x + 2)) / box.k;
                            const ly = box.monitor.y + (box.y - (box.modelData.y + 2)) / box.k;
                            box.x = Qt.binding(() => box.modelData.x + 2);
                            box.y = Qt.binding(() => box.modelData.y + 2);
                            Displays.moveTo(box.modelData.name, lx, ly);
                        }
                    }
                }
            }
        }

        StyledText {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spacing.xs
            anchors.horizontalCenter: parent.horizontalCenter
            visible: Displays.loaded && Displays.monitors.length > 1
            text: I18n.t("Drag a screen to move it, click it to make it the primary one")
            font.pixelSize: Theme.font.small
            color: Theme.colors.outline
        }

        StyledText {
            anchors.centerIn: parent
            visible: !Displays.loaded
            text: I18n.t("Reading hyprctl monitors")
            font.pixelSize: Theme.font.small
            color: Theme.colors.outline
        }
    }

    Section {
        visible: Displays.monitors.filter(m => !m.disabled).length > 1
        title: I18n.t("Primary screen")
        note: I18n.t("Sits at 0x0, opens workspace 1 and is the primary screen for X11 apps; shell windows go there when no screen has focus.")

        SettingRow {
            label: I18n.t("Primary screen")
            Choice {
                options: [{ id: "", label: I18n.t("None") }].concat(Displays.monitors.filter(m => !m.disabled).map(m => ({ id: m.name, label: m.name })))
                value: Displays.primary
                onPicked: id => {
                    if (id === "")
                        Displays.primary = "";
                    else
                        Displays.setPrimary(id);
                }
            }
        }
    }

    Repeater {
        model: Displays.monitors

        Section {
            id: card
            required property var modelData
            readonly property var m: modelData

            title: m.name
            note: m.description

            SettingRow {
                label: I18n.t("Enabled")
                description: Displays.monitors.filter(o => !o.disabled).length === 1 && !card.m.disabled ? I18n.t("The last screen on stays on") : ""
                Switch {
                    checked: !card.m.disabled
                    onClicked: Displays.set(card.m.name, "disabled", !card.m.disabled)
                }
            }
            SettingRow {
                id: bright
                readonly property var output: Brightness.forOutput(card.m.name)
                objectName: "brightness-" + card.m.name
                visible: !card.m.disabled && (!!output || Brightness.scanned)
                label: I18n.t("Brightness")
                description: output ? (output.kind === "ddc" ? I18n.t("Over the monitor's DDC/CI") : "") : (Brightness.ddcNote === "noddcutil" ? I18n.t("Not adjustable: install ddcutil, and turn on DDC/CI in the monitor's menu") : Brightness.ddcNote === "noi2c" ? I18n.t("Not adjustable: the i2c-dev kernel module isn't loaded (sudo modprobe i2c-dev; the installer loads it at every boot)") : Brightness.ddcNote === "noperm" ? I18n.t("Not adjustable: ddcutil may not open /dev/i2c-* (it needs its udev rule or the i2c group; log in again after)") : I18n.t("Not adjustable: turn on DDC/CI in the monitor's menu and install ddcutil"))
                NumberSlider {
                    visible: !!bright.output
                    from: 0.01
                    to: 1
                    value: bright.output && bright.output.value >= 0 ? bright.output.value : 0.5
                    format: v => Math.round(v * 100) + "%"
                    onMoved: Brightness.setOutput(card.m.name, value)
                }
            }
            SettingRow {
                visible: !card.m.disabled
                label: I18n.t("Resolution")
                Dropdown {
                    options: card.m.modes
                    value: card.m.mode
                    label: v => v.replace("@", "  ") + " Hz"
                    onPicked: v => Displays.set(card.m.name, "mode", v)
                }
            }
            SettingRow {
                visible: !card.m.disabled
                label: I18n.t("Scale")
                description: I18n.t("Whole logical pixels only")
                Choice {
                    options: D.scalesFor(card.m.mode).map(s => ({ id: String(s), label: page.scaleLabel(s) }))
                    value: String(card.m.scale)
                    onPicked: id => Displays.set(card.m.name, "scale", Number(id))
                }
            }
            SettingRow {
                visible: !card.m.disabled
                label: I18n.t("Rotation")
                Choice {
                    options: page.rotations
                    value: String(card.m.transform)
                    onPicked: id => Displays.set(card.m.name, "transform", Number(id))
                }
            }
            SettingRow {
                visible: !card.m.disabled
                label: I18n.t("Position")
                description: I18n.t("Top-left corner in logical pixels")
                Field {
                    id: pos
                    implicitWidth: 120
                    mono: true
                    text: card.m.x + "x" + card.m.y
                    onCommitted: t => {
                        const p = /^\s*(-?\d+)\s*[x,]\s*(-?\d+)\s*$/.exec(t);
                        if (!p)
                            return pos.reset();
                        Displays.set(card.m.name, "x", Number(p[1]));
                        Displays.set(card.m.name, "y", Number(p[2]));
                    }
                }
            }
            SettingRow {
                visible: !card.m.disabled
                label: I18n.t("Adaptive sync")
                description: I18n.t("VRR, for screens that support it")
                Switch {
                    checked: card.m.vrr
                    onClicked: Displays.set(card.m.name, "vrr", !card.m.vrr)
                }
            }
        }
    }

    Section {
        title: I18n.t("Apply")
        note: Displays.status !== "" ? I18n.t(Displays.status) : Displays.lua ? I18n.t("Hyprland's Lua config: changes go to ~/.config/hypr/sxmshell-monitors.lua, which sxmshell.lua loads.") : I18n.t("Saved rules take effect when hyprland.conf has: %1", [page.sourceLine])

        SettingRow {
            label: Displays.confirming ? I18n.t("Keep these settings?") : I18n.t("Try the changes")
            description: Displays.confirming ? I18n.t("Going back in %1 s", [Displays.countdown]) : Displays.dirty ? I18n.t("Goes back by itself after 15 s unless you keep it") : I18n.t("Nothing changed")
            Row {
                spacing: Theme.spacing.sm
                TextButton {
                    visible: !Displays.confirming
                    text: I18n.t("Reload")
                    onClicked: Displays.refresh()
                }
                TextButton {
                    visible: !Displays.confirming
                    primary: Displays.dirty && !Displays.noDriver
                    busy: !Displays.dirty || Displays.noDriver
                    text: I18n.t("Apply")
                    onClicked: Displays.apply()
                }
                TextButton {
                    visible: Displays.confirming
                    text: I18n.t("Revert")
                    onClicked: Displays.revert()
                }
                TextButton {
                    visible: Displays.confirming
                    primary: true
                    text: I18n.t("Keep")
                    onClicked: Displays.keep()
                }
            }
        }
        SettingRow {
            visible: !Displays.lua
            label: I18n.t("Save to a file")
            description: I18n.t("~/.config/hypr/sxmshell-monitors.conf")
            Row {
                spacing: Theme.spacing.sm
                TextButton {
                    text: I18n.t("Copy source line")
                    onClicked: Quickshell.clipboardText = page.sourceLine
                }
                TextButton {
                    text: I18n.t("Save")
                    busy: Displays.confirming
                    onClicked: if (!Displays.confirming)
                        Displays.save()
                }
            }
        }
    }
}
