import QtQuick
import Quickshell
import qs.components
import qs.themes

// The newest notification, summarised: icon, summary, first lines of body.
Item {
    id: root

    property var notification: null
    readonly property int maxWidth: 560 - 2 * Theme.spacing.lg
    readonly property string iconSource: {
        const n = notification;
        if (!n)
            return "";
        if (n.image)
            return n.image;
        if (n.appIcon)
            return n.appIcon.startsWith("/") ? "file://" + n.appIcon : n.appIcon.includes("://") ? n.appIcon : Quickshell.iconPath(n.appIcon, true);
        return "";
    }
    readonly property string plainBody: (notification?.body ?? "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim()

    implicitWidth: Math.min(maxWidth, 40 + Theme.spacing.md + Math.max(summary.implicitWidth, body.implicitWidth))
    implicitHeight: 64

    Rectangle {
        id: badge

        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        radius: Theme.shape.medium
        color: img.status === Image.Ready ? "transparent" : Theme.colors.surfaceContainerHighest
        clip: true

        Icon {
            anchors.centerIn: parent
            visible: img.status !== Image.Ready
            icon: "notifications"
            size: 18
            color: Theme.colors.onSurfaceVariant
        }
        Image {
            id: img
            anchors.fill: parent
            anchors.margins: 4
            source: root.iconSource
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            // Notification pictures can be large; decode them small.
            sourceSize: Qt.size(96, 96)
            visible: status === Image.Ready
        }
    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: Theme.spacing.md
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        StyledText {
            id: summary
            width: parent.width
            text: (root.notification?.appName ? root.notification.appName + " · " : "") + (root.notification?.summary ?? "")
            textFormat: Text.PlainText
            font.weight: Font.Medium
            color: Theme.colors.onSurface
            elide: Text.ElideRight
            maximumLineCount: 1
        }
        StyledText {
            id: body
            width: parent.width
            visible: text !== ""
            text: root.plainBody
            textFormat: Text.PlainText
            color: Theme.colors.onSurfaceVariant
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 2
        }
    }
}
