import QtQuick
import qs.themes

// Short text setting. Commits on Enter or when focus leaves.
Rectangle {
    id: root

    property string text: ""
    property string placeholder: ""
    property bool mono: false
    readonly property alias value: input.text
    signal committed(string text)
    // Enter was pressed (after committed, if the text changed).
    signal accepted

    function focusInput() {
        input.forceActiveFocus();
    }

    // Throw away what was typed and show `text` again (for rejected input).
    function reset() {
        input.text = Qt.binding(() => root.text);
    }

    implicitWidth: 240
    implicitHeight: 32
    radius: Theme.shape.medium
    color: Theme.colors.surfaceContainerLow
    border.width: 1
    border.color: Theme.hairline(input.activeFocus ? 0.18 : 0.08)

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: Theme.spacing.md
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        text: root.text
        color: Theme.colors.onSurface
        selectionColor: Theme.alpha(Theme.colors.accent, 0.35)
        font.family: root.mono ? Theme.font.mono : Theme.font.family
        font.pixelSize: root.mono ? 12 : Theme.font.body
        onEditingFinished: if (text !== root.text)
            root.committed(text)
        onAccepted: root.accepted()

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === "" && !input.activeFocus
            text: root.placeholder
            font: input.font
            color: Theme.colors.outline
        }
    }
}
