import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.themes

// Asks for one line of text: a key's name, a cellar's new name...
//   prompt.ask(title, label, initial, buttonLabel, text => use(text))
Sheet {
    id: root

    property string label: ""
    property string button: ""
    property string initial: ""
    property var action: null

    function ask(title, label, initial, button, action) {
        root.title = title;
        root.label = label;
        root.initial = initial;
        root.button = button;
        root.action = action;
        field.reset();
        open = true;
        field.focusInput();
    }

    function accept() {
        const t = field.value.trim();
        if (!t)
            return;
        const a = root.action;
        root.close();
        if (a)
            a(t);
    }

    cardWidth: 440

    StyledText {
        Layout.fillWidth: true
        text: root.label
        wrapMode: Text.Wrap
        color: Theme.colors.onSurfaceVariant
    }
    Field {
        id: field
        objectName: "promptField"
        Layout.fillWidth: true
        text: root.initial
        onAccepted: root.accept()
    }

    actions: [
        TextButton {
            text: I18n.t("Cancel")
            onClicked: root.close()
        },
        TextButton {
            text: root.button
            primary: true
            enabled: field.value.trim() !== ""
            onClicked: root.accept()
        }
    ]
}
