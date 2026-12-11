import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.components
import qs.integrations
import qs.services
import qs.themes

// The area to record (Super+Shift+R, R in the screenshot bar), on the
// focused screen: drag to pick it, a click takes the whole screen, Esc
// cancels. Only dims the screen (nothing is frozen); it is gone before the
// recording starts.
WlrLayershell {
    id: root

    // Built on demand (Performance): opens just after it is built.
    property bool _built: false
    Component.onCompleted: Qt.callLater(() => root._built = true)
    readonly property bool open: Recorder.choosing && _built
    // The area being dragged, in this screen's logical pixels.
    property rect sel: Qt.rect(0, 0, 0, 0)
    property point from: Qt.point(0, 0)
    property bool dragging: false

    // An area on this screen (logical pixels) to record.
    function confirm(r) {
        const x = (screen?.x ?? 0) + r.x, y = (screen?.y ?? 0) + r.y;
        Recorder.pickArea(x, y, r.width, r.height);
    }
    function wholeScreen() {
        confirm(Qt.rect(0, 0, width, height));
    }

    screen: Compositor.focusedScreen
    namespace: "sxmshell-record-picker"
    visible: open
    color: "transparent"
    layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onOpenChanged: {
        sel = Qt.rect(0, 0, 0, 0);
        dragging = false;
    }

    Item {
        anchors.fill: parent
        focus: root.open
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                Recorder.cancelPick();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.wholeScreen();
                event.accepted = true;
            }
        }

        // Dimmed outside the area (four bands around it).
        readonly property color shade: Theme.alpha("#000000", 0.45)
        Rectangle {
            x: 0
            y: 0
            width: parent.width
            height: root.sel.height > 0 ? root.sel.y : parent.height
            color: parent.shade
        }
        Rectangle {
            visible: root.sel.height > 0
            x: 0
            y: root.sel.y + root.sel.height
            width: parent.width
            height: parent.height - y
            color: parent.shade
        }
        Rectangle {
            visible: root.sel.height > 0
            x: 0
            y: root.sel.y
            width: root.sel.x
            height: root.sel.height
            color: parent.shade
        }
        Rectangle {
            visible: root.sel.height > 0
            x: root.sel.x + root.sel.width
            y: root.sel.y
            width: parent.width - x
            height: root.sel.height
            color: parent.shade
        }
        Rectangle {
            visible: root.sel.width > 0
            x: root.sel.x - 1
            y: root.sel.y - 1
            width: root.sel.width + 2
            height: root.sel.height + 2
            color: "transparent"
            border.width: 2
            border.color: Theme.colors.error
        }
        StyledText {
            visible: root.sel.width > 0
            x: root.sel.x
            y: root.sel.y > 28 ? root.sel.y - 24 : root.sel.y + root.sel.height + 6
            text: Math.round(root.sel.width) + " × " + Math.round(root.sel.height)
            font.pixelSize: Theme.font.small
            color: "#ffffff"
        }

        Rectangle {
            visible: !root.dragging
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: parent.height * 0.12
            width: hint.implicitWidth + 2 * Theme.spacing.lg
            height: hint.implicitHeight + 2 * Theme.spacing.md
            radius: Theme.shape.large
            color: Theme.colors.surfaceContainer
            StyledText {
                id: hint
                anchors.centerIn: parent
                text: I18n.t("Drag to pick the area to record · click: whole screen · Esc cancel")
                color: Theme.colors.onSurface
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: mouse => {
                if (mouse.button === Qt.RightButton) {
                    Recorder.cancelPick();
                    return;
                }
                root.from = Qt.point(mouse.x, mouse.y);
                root.sel = Qt.rect(mouse.x, mouse.y, 0, 0);
                root.dragging = true;
            }
            onPositionChanged: mouse => {
                if (!root.dragging)
                    return;
                const x = Math.max(0, Math.min(mouse.x, root.width)), y = Math.max(0, Math.min(mouse.y, root.height));
                root.sel = Qt.rect(Math.min(root.from.x, x), Math.min(root.from.y, y), Math.abs(x - root.from.x), Math.abs(y - root.from.y));
            }
            onReleased: mouse => {
                if (!root.dragging)
                    return;
                root.dragging = false;
                if (root.sel.width >= 8 && root.sel.height >= 8)
                    root.confirm(root.sel);
                else
                    root.wholeScreen();
            }
        }
    }
}
