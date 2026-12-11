pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// Make or change one registry value.
Sheet {
    id: root

    property string key: ""
    property var value: null           // null = a new value
    property string type: "REG_SZ"
    property string error: ""
    readonly property bool multiline: type === "REG_MULTI_SZ" || type === "REG_BINARY"

    signal ask(string title, string text, string button, var action)

    function show(key, value) {
        root.key = key;
        root.value = value;
        root.type = value ? value.type : "REG_SZ";
        root.error = "";
        const t = value ? CJ.editText(value.type, value.data) : "";
        nameField.reset();
        dataField.text = multiline ? "" : t;
        dataBox.text = multiline ? t : "";
        dataField.reset();
        dataBox.reset();
        open = true;
        if (value)
            (multiline ? dataBox : dataField).focusInput();
        else
            nameField.focusInput();
    }

    function save() {
        const name = value ? value.name : nameField.value.trim();
        if (!value && name === "" && Cellar.regValues.some(v => v.name === "")) {
            error = I18n.t("Give the value a name");
            return;
        }
        if (!value && Cellar.regValues.some(v => v.name.toLowerCase() === name.toLowerCase() && name !== "")) {
            error = I18n.t("This key already has a value called %1", [name]);
            return;
        }
        const r = CJ.parseInput(type, multiline ? dataBox.value : dataField.value);
        if (r.error) {
            error = I18n.t(r.error);
            return;
        }
        Cellar.setValue(key, name, type, r.data);
        close();
    }

    cardWidth: 560
    title: value ? (value.name === "" ? I18n.t("(Default)") : value.name) : I18n.t("New value")
    subtitle: CJ.shortRoot(key.split("\\")[0]) + key.slice(key.indexOf("\\"))

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Theme.spacing.md
        rowSpacing: Theme.spacing.sm

        StyledText {
            visible: !root.value
            text: I18n.t("Name")
            color: Theme.colors.onSurfaceVariant
        }
        Field {
            id: nameField
            objectName: "valueName"
            visible: !root.value
            Layout.fillWidth: true
            mono: true
            placeholder: I18n.t("Leave empty for (Default)")
        }

        StyledText {
            text: I18n.t("Type")
            color: Theme.colors.onSurfaceVariant
        }
        Dropdown {
            objectName: "valueType"
            Layout.fillWidth: true
            options: CJ.TYPES
            value: root.type
            mono: false
            label: v => I18n.t(CJ.typeLabel(v)) + "  ·  " + v
            onPicked: v => {
                // Carry what's typed over where it makes sense.
                const before = root.multiline ? dataBox.value : dataField.value;
                root.type = v;
                root.error = "";
                if (root.multiline) {
                    dataBox.text = before;
                    dataBox.reset();
                } else {
                    dataField.text = before.split("\n")[0];
                    dataField.reset();
                }
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 6
            text: I18n.t("Value")
            color: Theme.colors.onSurfaceVariant
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs
            Field {
                id: dataField
                objectName: "valueData"
                visible: !root.multiline
                Layout.fillWidth: true
                mono: true
                placeholder: CJ.isNumber(root.type) ? "0  ·  0x1F" : ""
                onAccepted: root.save()
            }
            TextBox {
                id: dataBox
                visible: root.multiline
                Layout.fillWidth: true
                Layout.preferredHeight: 140
                placeholder: root.type === "REG_BINARY" ? "0a ff 3c" : I18n.t("One item per line")
            }
            StyledText {
                Layout.fillWidth: true
                text: root.error !== "" ? root.error : root.type === "REG_EXPAND_SZ" ? I18n.t("Windows fills in %VARIABLES% like %APPDATA% when it reads this.") : CJ.isNumber(root.type) ? I18n.t("A whole number. Hex starts with 0x.") : ""
                visible: text !== ""
                wrapMode: Text.Wrap
                font.pixelSize: Theme.font.small
                color: root.error !== "" ? Theme.colors.error : Theme.colors.onSurfaceVariant
            }
        }
    }

    actions: [
        TextButton {
            visible: root.value !== null
            text: I18n.t("Delete")
            icon: "delete"
            onClicked: {
                const k = root.key;
                const n = root.value.name;
                root.close();
                root.ask(I18n.t("Delete this value?"), I18n.t("%1 is removed from %2.", [n === "" ? I18n.t("(Default)") : n, k.split("\\").pop()]), I18n.t("Delete"), () => Cellar.deleteValue(k, n));
            }
        },
        TextButton {
            text: I18n.t("Cancel")
            onClicked: root.close()
        },
        TextButton {
            objectName: "saveValue"
            text: I18n.t("Save")
            icon: "check"
            primary: true
            onClicked: root.save()
        }
    ]
}
