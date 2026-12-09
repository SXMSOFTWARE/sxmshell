import QtQuick
import qs.config
import qs.components
import qs.integrations
import qs.services
import qs.themes

// Title of the focused window, with its application icon.
Item {
    id: root

    readonly property string title: Compositor.activeTitle
    readonly property var app: Apps.find(Compositor.activeAppId)

    property bool shown: title !== ""
    implicitWidth: Math.min(Config.bar.activeWindowMaxWidth, row.implicitWidth) + Theme.spacing.sm * 2
    implicitHeight: 32

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.spacing.sm
        width: Math.min(Config.bar.activeWindowMaxWidth, implicitWidth)
        spacing: Theme.spacing.sm

        Image {
            id: appIcon
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            sourceSize: Qt.size(36, 36)
            source: root.app ? Apps.iconFor(root.app) : ""
            visible: status === Image.Ready
            asynchronous: true
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Config.bar.activeWindowMaxWidth - (appIcon.visible ? 26 : 0))
            text: root.title
            textFormat: Text.PlainText
            color: Theme.colors.onSurfaceVariant
        }
    }
}
