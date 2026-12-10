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

// Monitors on Hyprland. Apply tries a change for 15 s; Keep holds it until
// Hyprland reloads, Save writes it to a file hyprland.conf can source.
ColumnLayout {
    id: page

    spacing: Theme.spacing.xl

    readonly property string sourceLine: "source = ~/.config/hypr/sxmshell-monitors.conf"
    readonly property var rotations: [{ id: "0", label: I18n.t("0°") }, { id: "1", label: I18n.t("90°") }, { id: "2", label: I18n.t("180°") }, { id: "3", label: I18n.t("270°") }]

    Component.onCompleted: if (!Displays.confirming)
        Displays.refresh()

    function scaleLabel(s) {
        return (Math.round(s * 100) / 100).toString() + "×";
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
                    x: modelData.x + 2
                    y: modelData.y + 2
                    width: modelData.w - 4
                    height: modelData.h - 4
                    radius: Theme.shape.small
                    color: Theme.colors.surfaceContainerHighest
                    border.width: 1
                    border.color: Theme.alpha(Theme.colors.onSurface, 0.14)

                    StyledText {
                        anchors.centerIn: parent
                        width: parent.width - 8
                        horizontalAlignment: Text.AlignHCenter
                        text: box.modelData.name
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.onSurfaceVariant
                    }
                }
            }
        }

        StyledText {
            anchors.centerIn: parent
            visible: !Displays.loaded
            text: I18n.t("Reading hyprctl monitors")
            font.pixelSize: Theme.font.small
            color: Theme.colors.outline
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
        note: Displays.status !== "" ? Displays.status : I18n.t("Saved rules take effect when hyprland.conf has: %1", [page.sourceLine])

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
                    primary: Displays.dirty
                    busy: !Displays.dirty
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
