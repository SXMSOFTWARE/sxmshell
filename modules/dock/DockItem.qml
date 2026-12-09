import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.themes

// One application in the dock.
Item {
    id: root

    property var item                       // { entry, windows, pinned, appId }
    property int size: 44
    property bool vertical: false
    property string position: "bottom"

    readonly property var entry: item?.entry ?? null
    readonly property var windows: item?.windows ?? []
    readonly property bool running: windows.length > 0
    readonly property bool focused: windows.some(w => w.activated)
    readonly property bool hovered: mouse.containsMouse
    property int cycleIndex: 0

    width: size
    height: size

    function activate() {
        if (!running) {
            Apps.launch(entry);
            return;
        }
        // Focus, or cycle through this app's windows when already focused.
        if (focused && windows.length > 1)
            cycleIndex = (cycleIndex + 1) % windows.length;
        windows[Math.min(cycleIndex, windows.length - 1)].activate();
    }

    function togglePin() {
        const id = entry ? entry.id.replace(/\.desktop$/, "") : item.appId;
        const pinned = Config.dock.pinned.slice();
        const i = pinned.findIndex(p => Apps.find(p) === entry || p === id);
        if (i >= 0)
            pinned.splice(i, 1);
        else
            pinned.push(id);
        Config.dock.pinned = pinned;
    }

    Item {
        id: iconBox

        anchors.centerIn: parent
        width: root.size
        height: root.size
        scale: root.hovered ? 1.06 : 1
        transformOrigin: root.position === "left" ? Item.Left : root.position === "right" ? Item.Right : Item.Bottom

        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.fast
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.shape.medium
            color: Theme.colors.surfaceContainerHigh
            visible: appIcon.status !== Image.Ready

            Icon {
                anchors.centerIn: parent
                icon: "deployed_code"
                size: root.size * 0.5
                color: Theme.colors.onSurfaceVariant
            }
        }

        Image {
            id: appIcon
            anchors.fill: parent
            anchors.margins: 2
            source: root.entry ? Apps.iconFor(root.entry) : Quickshell.iconPath(root.item?.appId ?? "", true)
            sourceSize: Qt.size(root.size * 2, root.size * 2)
            asynchronous: true
            smooth: true
            mipmap: true
        }
    }

    // Running indicator: a grey dot; the focused app gets a short accent bar.
    Rectangle {
        visible: root.running
        width: root.vertical ? 2 : (root.focused ? 12 : 4)
        height: root.vertical ? (root.focused ? 12 : 4) : (root.focused ? 2 : 4)
        radius: 2
        color: root.focused ? Theme.colors.accent : Theme.colors.onSurfaceVariant
        x: root.vertical ? (root.position === "left" ? -6 : root.width + 2) : (root.width - width) / 2
        y: root.vertical ? (root.height - height) / 2 : root.height + 3

        Behavior on width {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }
    }

    DockLabel {
        target: root
        text: root.entry?.name ?? root.item?.appId ?? ""
        shown: root.hovered
        position: root.position
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton)
                root.togglePin();
            else if (event.button === Qt.MiddleButton && root.entry)
                Apps.launch(root.entry);
            else
                root.activate();
        }
    }
}
