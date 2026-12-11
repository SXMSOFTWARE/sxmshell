import QtQuick
import qs.components
import qs.themes

// Several lines of text: environment variables, notes, a value's lines.
Rectangle {
    id: root

    property string text: ""
    property string placeholder: ""
    property bool mono: true
    readonly property alias value: edit.text

    function focusInput() {
        edit.forceActiveFocus();
    }

    function reset() {
        edit.text = Qt.binding(() => root.text);
    }

    implicitWidth: 320
    implicitHeight: 120
    radius: Theme.shape.medium
    color: Theme.colors.surfaceContainerLow
    border.width: 1
    border.color: Theme.hairline(edit.activeFocus ? 0.18 : 0.08)

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: Theme.spacing.sm
        anchors.leftMargin: Theme.spacing.md
        clip: true
        contentWidth: width
        contentHeight: edit.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        function ensureVisible(r) {
            if (contentY >= r.y)
                contentY = r.y;
            else if (contentY + height <= r.y + r.height)
                contentY = r.y + r.height - height;
        }

        TextEdit {
            id: edit
            width: flick.width
            text: root.text
            wrapMode: TextEdit.Wrap
            selectByMouse: true
            color: Theme.colors.onSurface
            selectionColor: Theme.alpha(Theme.colors.accent, 0.35)
            font.family: root.mono ? Theme.font.mono : Theme.font.family
            font.pixelSize: root.mono ? 12 : Theme.font.body
            onCursorRectangleChanged: flick.ensureVisible(cursorRectangle)
            Keys.onEscapePressed: event => event.accepted = false

            StyledText {
                visible: edit.text === "" && !edit.activeFocus
                text: root.placeholder
                font: edit.font
                color: Theme.colors.outline
            }
        }
    }
}
