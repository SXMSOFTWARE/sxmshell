import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.themes

// "Are you sure?" for steps that can't be taken back.
//   confirm.ask(title, text, buttonLabel, () => doIt())
Sheet {
    id: root

    property string text: ""
    property string button: ""
    property bool danger: true
    property var action: null

    function ask(title, text, button, action, danger) {
        root.title = title;
        root.text = text;
        root.button = button;
        root.action = action;
        root.danger = danger !== false;
        root.open = true;
    }

    cardWidth: 440

    StyledText {
        Layout.fillWidth: true
        text: root.text
        wrapMode: Text.Wrap
        color: Theme.colors.onSurfaceVariant
    }

    actions: [
        TextButton {
            text: I18n.t("Cancel")
            onClicked: root.close()
        },
        TextButton {
            objectName: "confirmButton"
            text: root.button
            primary: true
            icon: root.danger ? "delete" : "check"
            onClicked: {
                const a = root.action;
                root.close();
                if (a)
                    a();
            }
        }
    ]
}
