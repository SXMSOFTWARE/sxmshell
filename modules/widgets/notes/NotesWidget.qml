import QtQuick
import qs.components
import qs.services
import qs.themes

// A sticky note. Click to type; the text is saved with the instance a
// moment after typing stops (Widgets.setSetting writes the config).
Item {
    id: root

    property var settings: ({ title: "Notes", mono: false, text: "" })
    // Set by the host: which instance to save into, and whether this is
    // the lock screen (read-only there).
    property string instanceId: ""
    property bool locked: false

    implicitWidth: 280
    implicitHeight: 200

    StyledText {
        id: title
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Theme.spacing.lg
        text: root.settings.title
        font.weight: Font.Medium
        visible: text !== ""
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: Theme.spacing.lg
        anchors.topMargin: title.visible ? Theme.spacing.lg + title.height + Theme.spacing.sm : Theme.spacing.lg
        contentHeight: edit.contentHeight
        clip: true

        TextEdit {
            id: edit
            objectName: "noteEdit"
            width: parent.width
            text: root.settings.text ?? ""
            wrapMode: TextEdit.Wrap
            readOnly: root.locked
            color: Theme.colors.onSurface
            selectionColor: Theme.alpha(Theme.colors.accent, 0.35)
            font.family: root.settings.mono ? Theme.font.mono : Theme.font.family
            font.pixelSize: Theme.font.body
            onTextChanged: if (activeFocus)
                save.restart()
            onActiveFocusChanged: if (!activeFocus && save.running) {
                save.stop();
                root.commit();
            }
        }
    }

    function commit() {
        if (!root.locked && root.instanceId !== "" && edit.text !== (root.settings.text ?? ""))
            Widgets.setSetting(root.instanceId, "text", edit.text);
    }

    Timer {
        id: save
        interval: 800
        onTriggered: root.commit()
    }
}
