pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// A new cellar: a name, what it's for, which Wine.
Sheet {
    id: root

    property string template: "music"
    property string runner: "system"
    property bool thenInstall: true
    readonly property var tpl: CJ.TEMPLATES.find(t => t.id === template)
    readonly property int dpi: CJ.dpiForScale(Hyprland.focusedMonitor?.scale ?? 1)

    // Made; if thenInstall, the window asks for an installer next.
    signal ready(string cellar, bool thenInstall)

    function show(name, template) {
        root.template = template || "music";
        root.runner = Cellar.runners.length ? Cellar.runners[0].id : "system";
        root.thenInstall = root.template !== "empty";
        nameField.text = name || I18n.t(root.tpl.label);
        nameField.reset();
        open = true;
        nameField.focusInput();
    }

    function make() {
        const name = nameField.value.trim();
        if (!name)
            return;
        const then = root.thenInstall;
        Cellar.create({ name: name, template: root.template, runner: root.runner, dpi: root.dpi }, r => root.ready(r.cellar, then));
        close();
    }

    cardWidth: 620
    title: I18n.t("New cellar")
    subtitle: I18n.t("A Windows folder of its own. Making one takes about half a minute.")

    Field {
        id: nameField
        objectName: "cellarName"
        Layout.fillWidth: true
        placeholder: I18n.t("Name")
        onAccepted: root.make()
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Theme.spacing.sm
        rowSpacing: Theme.spacing.sm

        Repeater {
            model: CJ.TEMPLATES
            Rectangle {
                id: t
                required property var modelData
                readonly property bool picked: root.template === modelData.id
                Layout.fillWidth: true
                implicitHeight: tRow.implicitHeight + Theme.spacing.md * 2
                radius: Theme.shape.large
                color: picked ? Theme.alpha(Theme.colors.accent, 0.12) : Theme.colors.surfaceContainer
                border.width: picked ? 2 : 1
                border.color: picked ? Theme.colors.accent : Theme.hairline(0.06)
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.anim.fast
                    }
                }
                Accessible.role: Accessible.RadioButton
                Accessible.name: I18n.t(modelData.label)
                Accessible.checked: picked

                RowLayout {
                    id: tRow
                    anchors.fill: parent
                    anchors.margins: Theme.spacing.md
                    spacing: Theme.spacing.md
                    Icon {
                        Layout.alignment: Qt.AlignTop
                        icon: t.modelData.icon
                        size: 24
                        filled: t.picked
                        color: t.picked ? Theme.colors.accent : Theme.colors.onSurfaceVariant
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            text: I18n.t(t.modelData.label)
                            font.weight: Font.Medium
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: I18n.t(t.modelData.detail)
                            wrapMode: Text.Wrap
                            font.pixelSize: Theme.font.small
                            color: Theme.colors.onSurfaceVariant
                        }
                    }
                }
                StateLayer {
                    onClicked: {
                        const wasDefault = nameField.value === I18n.t(root.tpl.label);
                        root.template = t.modelData.id;
                        root.thenInstall = t.modelData.id !== "empty";
                        if (wasDefault) {
                            nameField.text = I18n.t(root.tpl.label);
                            nameField.reset();
                        }
                    }
                }
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: root.template === "music" && !Cellar.tools.wineasio
        text: I18n.t("WineASIO isn't installed. FL Studio still works with its own FL Studio ASIO driver; for lower latency install wineasio from the AUR first.")
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.small
        color: Theme.colors.onSurfaceVariant
    }
    StyledText {
        Layout.fillWidth: true
        visible: (root.template === "gaming" || root.template === "music") && !Cellar.tools.winetricks
        text: I18n.t("winetricks isn't installed, so fonts and DXVK are skipped. sudo pacman -S winetricks adds them.")
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.small
        color: Theme.colors.warning
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.md
        StyledText {
            text: I18n.t("Wine")
            color: Theme.colors.onSurfaceVariant
        }
        Dropdown {
            Layout.fillWidth: true
            mono: false
            options: Cellar.runners.map(r => r.id)
            value: root.runner
            label: v => {
                const r = Cellar.runners.find(x => x.id === v);
                return r ? r.label : v;
            }
            onPicked: v => root.runner = v
        }
        StyledText {
            text: I18n.t("Scaling %1%", [Math.round(root.dpi / 96 * 100)])
            font.pixelSize: Theme.font.small
            color: Theme.colors.onSurfaceVariant
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: root.template !== "empty"
        spacing: Theme.spacing.sm
        Switch {
            checked: root.thenInstall
            onClicked: root.thenInstall = !root.thenInstall
        }
        StyledText {
            Layout.fillWidth: true
            text: root.template === "music" ? I18n.t("Then choose the FL Studio installer") : I18n.t("Then choose an installer")
            wrapMode: Text.Wrap
        }
    }

    actions: [
        TextButton {
            text: I18n.t("Cancel")
            onClicked: root.close()
        },
        TextButton {
            objectName: "makeCellar"
            text: I18n.t("Make it")
            icon: "add"
            primary: true
            enabled: nameField.value.trim() !== ""
            onClicked: root.make()
        }
    ]
}
