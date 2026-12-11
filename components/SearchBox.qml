import QtQuick
import qs.themes

// The search field used by the launcher-like panels and Settings: an icon,
// the text, a hint while it is empty and room on the right for a count.
//   SearchBox { id: search; placeholder: I18n.t("Search"); onKeyPressed: e => ... }
// A focus scope, so `focus: true` on it lands in the text field.
FocusScope {
    id: root

    property alias text: field.text
    property alias cursorPosition: field.cursorPosition
    property alias inputFont: field.font
    readonly property alias inputFocus: field.activeFocus
    property string icon: "search"
    property string placeholder: ""
    // 44 px with title-size text for the big panels, 32 px for Settings.
    property bool large: false
    // Things shown at the right end, like a result count.
    default property alias trailing: trail.data
    signal keyPressed(var event)

    function focusInput() {
        field.forceActiveFocus();
    }

    implicitWidth: 240
    implicitHeight: large ? 44 : 32

    Rectangle {
        anchors.fill: parent
        radius: Theme.shape.medium
        color: Theme.colors.surfaceContainer
        border.width: 1
        border.color: Theme.hairline(field.activeFocus ? 0.16 : 0.08)
    }

    Icon {
        id: glyph
        anchors.left: parent.left
        anchors.leftMargin: root.large ? Theme.spacing.lg : Theme.spacing.sm
        anchors.verticalCenter: parent.verticalCenter
        icon: root.icon
        size: root.large ? 18 : Theme.size.iconSm
        color: Theme.colors.onSurfaceVariant
    }

    TextInput {
        id: field
        anchors.left: glyph.right
        anchors.right: trail.left
        anchors.leftMargin: root.large ? Theme.spacing.md : Theme.spacing.sm
        anchors.rightMargin: Theme.spacing.sm
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.colors.onSurface
        selectionColor: Theme.alpha(Theme.colors.accent, 0.35)
        selectedTextColor: Theme.colors.onSurface
        font.family: Theme.font.family
        font.pixelSize: root.large ? Theme.font.title : Theme.font.body
        clip: true
        focus: true
        Keys.onPressed: event => root.keyPressed(event)
        Accessible.role: Accessible.EditableText
        Accessible.name: root.placeholder

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: field.text === "" && root.placeholder !== ""
            text: root.placeholder
            font.pixelSize: field.font.pixelSize
            color: Theme.colors.outline
        }
    }

    Row {
        id: trail
        anchors.right: parent.right
        anchors.rightMargin: root.large ? Theme.spacing.lg : Theme.spacing.sm
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing.sm
    }
}
