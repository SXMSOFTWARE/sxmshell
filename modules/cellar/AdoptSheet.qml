import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes

// A Wine prefix made elsewhere (Bottles, Lutris, ~/.wine): use it where it is.
Sheet {
    id: root

    property string path: ""

    function show() {
        path = "";
        nameField.text = "";
        nameField.reset();
        open = true;
    }

    cardWidth: 520
    title: I18n.t("Add an existing prefix")
    subtitle: I18n.t("SxMcellar uses the folder where it is and doesn't move it. Deleting the cellar later only forgets it.")

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm
        StyledText {
            Layout.fillWidth: true
            text: root.path || I18n.t("No folder chosen")
            elide: Text.ElideMiddle
            font.family: Theme.font.mono
            font.pixelSize: 12
            color: root.path ? Theme.colors.onSurface : Theme.colors.outline
        }
        TextButton {
            text: I18n.t("Choose a folder")
            icon: "folder_open"
            onClicked: Cellar.pick("dir", f => {
                root.path = f;
                if (!nameField.value.trim()) {
                    nameField.text = f.split("/").filter(x => x && x !== "prefix" && x !== "pfx").pop() || "";
                    nameField.reset();
                }
            })
        }
    }
    Field {
        id: nameField
        Layout.fillWidth: true
        placeholder: I18n.t("Name")
    }

    actions: [
        TextButton {
            text: I18n.t("Cancel")
            onClicked: root.close()
        },
        TextButton {
            text: I18n.t("Add")
            icon: "add"
            primary: true
            enabled: root.path !== "" && nameField.value.trim() !== ""
            onClicked: {
                Cellar.adopt(root.path, nameField.value.trim());
                root.close();
            }
        }
    ]
}
